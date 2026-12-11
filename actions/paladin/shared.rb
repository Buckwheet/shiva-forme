module Shiva
  module Paladin
    REJUV_CD = 305.0
    SHORT_CD = 15.5
    PUMMEL_CD = 20.5

    STRING_ON_RE = /begins tugging on your very existence/i
    STRING_OFF_RE = /tugging on your very existence ceases|Lacking the essence to feed your|tugging sensation in your limbs begins to fade/i
    OVEREXERT_RE = /loud \*POP\* come from your muscles|muscles ache much too badly/i
    ABORT_RE = /already dead|little bit late|do not currently have a target|lying down|What were you referring to|\bwhat\?|Wait \d+ sec|\.\.\.wait \d+ sec/i
    OWN_SINGLE_RE = /^(?:You (?:throw|swing|hurl)\b|With deliberate brutality, you bring your\b|With a quick flick of your wrist, you deftly send\b)/i
    OWN_AOE_RE = /^You wheel your .* to pulverize\b/i
    OTHER_ACTOR_RE = /^(?!You\b|With deliberate brutality\b|With a quick flick of your wrist\b)[A-Z][a-z]+ (?:fires|throws|swings|attempts to punch|slashes|thrusts|hurls|launches|angles|turns|sweeps|nocks)\b/
    STOP_RE = Regexp.union(/Roundtime:/i, ABORT_RE, OVEREXERT_RE)
    PUMMEL_STOP_RE = Regexp.union(/assault complete/i, ABORT_RE, OVEREXERT_RE)

    DEFAULT_CONFIG = {
      enabled: false,
      weapon_noun: "hammer",
      mode: "hybrid",
      attack_stance: "offensive",
      defend_stance: "defensive",
      max_cycle: 5,
      min_stam: 60,
      maneuver_stam: 75,
      min_mana: 50,
      rejuv_stam: 100,
      trample: false,
      excoriate: false,
      reset_mode: "raise"
    }.freeze

    def self.state
      $paladin_hammer_state ||= {
        active: false,
        swings: 0,
        overexerted_until: Time.at(0),
        last_rejuv: Time.at(0),
        last_trample: Time.at(0),
        last_throw: Time.at(0),
        last_pulverize: Time.at(0),
        last_excoriate: Time.at(0),
        last_chastise: Time.at(0),
        last_pummel: Time.at(0)
      }
    end

    def self.config
      cfg = nil
      if defined?(Shiva::Config) && Shiva::Config.respond_to?(:paladin)
        cfg = Shiva::Config.paladin rescue nil
      end
      cfg = (cfg || {}).each_with_object({}) { |(k, v), h| h[k.to_sym] = v }
      DEFAULT_CONFIG.merge(cfg)
    end

    def self.enabled?
      config[:enabled] == true
    end

    def self.mana
      Char.respond_to?(:mana) ? Char.mana : 0
    end

    def self.overexerted?
      return true if defined?(Effects::Debuffs) && Effects::Debuffs.respond_to?(:active?) && Effects::Debuffs.active?("Overexerted")
      Time.now < state[:overexerted_until]
    end

    def self.ready?(cooldown_name, state_key, fallback_cd)
      return false if defined?(Effects::Cooldowns) && Effects::Cooldowns.respond_to?(:active?) && Effects::Cooldowns.active?(cooldown_name)
      (Time.now - state[state_key]) >= fallback_cd
    end

    def self.ok_stam?
      !overexerted? && Char.stamina >= config[:maneuver_stam]
    end

    def self.can_run_string?
      !overexerted? && Char.stamina >= config[:min_stam] && mana >= config[:min_mana]
    end

    def self.activate_string
      attempts = 0
      while attempts < 2
        attempts += 1
        waitrt?
        res = dothistimeout("raise my #{config[:weapon_noun]}", 3, Regexp.union(STRING_ON_RE, STRING_OFF_RE))
        if res =~ STRING_ON_RE
          state[:active] = true
          state[:swings] = 0
          return
        elsif res =~ STRING_OFF_RE
          state[:active] = false
          state[:swings] = 0
        end
        next
      end
    end

    def self.deactivate_string
      waitrt?
      res = dothistimeout("raise my #{config[:weapon_noun]}", 3, Regexp.union(STRING_OFF_RE, STRING_ON_RE))
      state[:active] = false if res =~ STRING_OFF_RE
      if config[:reset_mode] == "stow"
        waitrt?
        fput "stow my #{config[:weapon_noun]}"
        pause 2.0
        fput "get my #{config[:weapon_noun]}"
      end
      state[:swings] = 0
    end

    def self.reset_if_capped
      return unless state[:active] && state[:swings] >= config[:max_cycle]
      deactivate_string
    end

    def self.sync_state_from_lines(lines)
      auto_off = lines.any? { |l| l =~ STRING_OFF_RE }
      popped = lines.any? { |l| l =~ OVEREXERT_RE }

      if auto_off
        state[:active] = false
        state[:swings] = 0
      end

      if popped
        state[:overexerted_until] = Time.now + 600
        deactivate_string if state[:active]
      end
    end

    def self.foe_alive?(foe)
      return false if foe.nil?
      status = foe.respond_to?(:status) ? foe.status : nil
      status = status.join(" ") if status.is_a?(Array)
      status = status.to_s
      status !~ /dead|gone/i
    end

    def self.resolve_live_target(foe, cmd, foes = nil)
      return [foe, cmd] if foe_alive?(foe)
      fallback = (foes || []).find { |f| foe_alive?(f) }
      return [nil, nil] if fallback.nil?
      [fallback, cmd.sub(/##{Regexp.escape(foe.id.to_s)}\b/, "##{fallback.id}")]
    end

    def self.enter_attack_stance
      stance = config[:attack_stance]
      return if stance.nil? || stance.empty? || stance == "none"
      return if checkstance.to_s.downcase == stance
      put "stance #{stance}"
    end

    def self.restore_defend_stance
      stance = config[:defend_stance]
      return if stance.nil? || stance.empty? || stance == "none"
      return if checkstance.to_s.downcase == stance
      put "stance #{stance}"
    end

    def self.execute_and_capture(cmd, stop_re, timeout = 3.5)
      lines = []
      deadline = Time.now + timeout
      clear
      put cmd
      while Time.now < deadline
        line = get?
        if line.nil?
          sleep 0.05
          next
        end
        lines << line
        break if line =~ stop_re
      end
      lines
    end

    def self.count_own_swings(lines)
      swings = 0
      mode = nil # :single or :aoe

      lines.each do |l|
        if l =~ OWN_AOE_RE
          mode = :aoe
        elsif l =~ OWN_SINGLE_RE
          mode = :single
        elsif l =~ /Roundtime:|Cast Roundtime/i || l =~ OTHER_ACTOR_RE
          mode = nil
        elsif mode && l =~ /^\s*(?:AS|CS): \+|evades the (?:missile|attack)|blocks the (?:missile|attack)/i
          swings += 1
          mode = nil if mode == :single
        end
      end

      swings
    end
  end
end
