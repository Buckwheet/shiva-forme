require_relative "hook"
require_relative "creature_traits"

module Shiva
  module Warrior
    CONFIG_DEFAULTS = {
      enabled: false,
      weapon_mode: :katar,
      enable_fury: true,
      enable_bearhug: false,
      enable_holler: false,
      enable_disarm: true,
      enable_berserk_break: true,
      use_shield_trample: false,
      use_shield_bash: false,
      use_shield_throw: false,
      reserve_floor: 25,
      high_budget_buffer: 45,
      emergency_floor: 5,
      aoe_min_upright: 2,
      bellow_all_min_upright: 2,
      safe_attack_stance: 'offensive',
      high_danger_attack_stance: 'advance',
      idle_stance: 'guarded',
      high_danger_idle_stance: 'defensive',
      pulse_seconds: 60,
      wall_margin: 100,
      dry_run: false,
      reaction_prompt: /^You could use this opportunity to (Riposte|Overpower|Reverse Strike)!$/
    }.freeze

    MOVE_COSTS = {
      riposte: 0,
      overpower: 0,
      reversestrike: 0,
      spinkick: 0,
      attack: 0,
      berserk: 15,
      yowlp: 10,
      bellow_single: 10,
      bellow_all: 18,
      growl: 8,
      cripple: 7,
      feint: 12,
      tackle: 12,
      disarm: 12,
      bearhug: 15,
      sattack: 20,
      fury: 10,
      flurry: 15,
      thrash: 15,
      wblade: 20,
      whirlwind: 20,
      clash: 20,
      shield_trample: 14,
      shield_bash: 9,
      shield_throw: 14
    }.freeze

    THREAT_WEIGHTS = [
      [/grim gigas skald/i,              100],
      [/eyeless black valravn/i,         85],
      [/withered shadow-cloaked draugr/i, 75],
      [/tattooed gigas berserker/i,      65],
      [/brawny gigas shield-maiden/i,    55],
      [/roiling crimson angargeist/i,    45],
      [/behemothic gorefrost golem/i,    20]
    ].freeze

    DISARMABLE_PATTERNS = [
      /grim gigas skald/i,
      /brawny gigas shield-maiden/i,
      /tattooed gigas berserker/i,
      /withered shadow-cloaked draugr/i
    ].freeze

    ETHEREAL_PATTERNS = [
      /roiling crimson angargeist/i
    ].freeze

    HARD_DISABLED_STATUS = /prone|sleeping|stunned|webbed|frozen/i
    SOFT_DISABLED_STATUS = /kneeling|sitting|rooted/i

    @reaction_ready = false
    @reaction_ready_at = nil
    @offered_reaction = nil
    @overexerted_until = Time.at(0)
    @last_rolls = {}
    @pending_attack_id = nil

    class << self
      attr_accessor :reaction_ready
    end

    def self.config
      cfg = {}
      if defined?(Shiva::Config) && Shiva::Config.respond_to?(:warrior)
        cfg = Shiva::Config.warrior rescue {}
      end
      cfg = (cfg || {}).each_with_object({}) { |(k, v), h| h[k.to_sym] = v }
      CONFIG_DEFAULTS.merge(cfg)
    end

    def self.enabled?
      config[:enabled] == true
    end

    def self.can_afford?(move, buffer: nil)
      return false if overexerted?

      cost = MOVE_COSTS.fetch(move.to_sym, 15)
      return true if cost.zero?

      floor = buffer.nil? ? config[:reserve_floor] : buffer
      Char.stamina.to_i >= (cost + floor)
    end

    def self.base_threat(foe)
      entry = THREAT_WEIGHTS.find { |pat, _| foe.name =~ pat }
      entry ? entry[1] : 30
    end

    def self.upright?(foe)
      return false if foe.nil?

      s = foe.status.to_s
      s !~ HARD_DISABLED_STATUS && s !~ /kneeling|sitting/i
    end

    def self.hard_disabled?(foe)
      foe.status.to_s =~ HARD_DISABLED_STATUS
    end

    def self.soft_disabled?(foe)
      foe.status.to_s =~ SOFT_DISABLED_STATUS
    end

    def self.score_foe(foe)
      score = base_threat(foe)
      if hard_disabled?(foe)
        score -= 80
      elsif soft_disabled?(foe)
        score -= 35
      else
        score += 100
      end
      score
    end

    def self.live_foes(foes)
      foes.select { |f| f && f.status.to_s !~ /dead|gone/i }
    end

    def self.upright_count(foes)
      live_foes(foes).count { |f| upright?(f) }
    end

    def self.best_foe(foes)
      live = live_foes(foes)
      non_walled = live.reject { |f| walled?(f) }
      pool = non_walled.empty? ? live : non_walled
      upright = pool.select { |f| upright?(f) }
      (upright.empty? ? pool : upright).max_by { |f| score_foe(f) }
    end

    def self.last_roll(id)
      roll = @last_rolls[id.to_s]
      return nil if roll.nil?
      if Time.now - roll[:at] > 30
        @last_rolls.delete(id.to_s)
        return nil
      end
      roll
    end

    def self.walled?(foe)
      return false if foe.nil?
      return false if foe.status.to_s =~ /dead|gone/i
      roll = last_roll(foe.id)
      return false if roll.nil?

      (roll[:as] + roll[:avd] + 100 - roll[:ds]) <= config[:wall_margin]
    end

    def self.clear_last_rolls!
      @last_rolls = {}
      @pending_attack_id = nil
    end

    def self.track_attack_roll(line)
      if line =~ /at you/i
        @pending_attack_id = nil
        return
      end
      if line =~ /^You\b.*?\bat\b.*?<a exist="(\d+)"/i
        @pending_attack_id = $1
        return
      end
      if @pending_attack_id && line =~ /AS: ([+-]\d+) vs DS: ([+-]\d+) with AvD: ([+-]\d+)/i
        @last_rolls[@pending_attack_id] = {
          as: Regexp.last_match(1).to_i,
          ds: Regexp.last_match(2).to_i,
          avd: Regexp.last_match(3).to_i,
          at: Time.now
        }
        @pending_attack_id = nil
      end
    end

    def self.prefer?(foe, foes)
      return true unless enabled?
      return true if foes.nil? || foes.empty?

      foe == best_foe(foes)
    end

    def self.danger(foes)
      live = live_foes(foes)
      upright = live.select { |f| upright?(f) }
      has_skald = upright.any? { |f| f.name =~ /grim gigas skald/i }
      has_valravn = upright.any? { |f| f.name =~ /eyeless black valravn/i }
      if has_skald || upright.length >= 3 || (has_valravn && upright.length >= 2)
        :high
      elsif upright.length >= 1 && upright.any? { |f| base_threat(f) >= 45 }
        :medium
      else
        :low
      end
    end

    def self.disarmable?(foe)
      return false unless config[:enable_disarm]

      DISARMABLE_PATTERNS.any? { |pat| foe.name =~ pat } || Shiva::CreatureTraits.weapon?(foe.name)
    end

    def self.sunderable?(foe)
      Shiva::CreatureTraits.shield?(foe.name)
    end

    def self.ethereal?(foe)
      ETHEREAL_PATTERNS.any? { |pat| foe.name =~ pat }
    end

    def self.buff_active?(name)
      defined?(Effects::Buffs) && Effects::Buffs.respond_to?(:active?) && Effects::Buffs.active?(name)
    end

    def self.reaction_pattern
      pattern = config[:reaction_prompt]
      return nil if pattern.nil?

      pattern = pattern.to_s
      return nil if pattern.empty?

      pattern.is_a?(Regexp) ? pattern : Regexp.new(pattern)
    end

    def self.reaction_ready?
      return false if reaction_pattern.nil?
      return false unless @reaction_ready == true
      return false if @reaction_ready_at.nil?
      return false if Time.now - @reaction_ready_at > 5

      true
    end

    def self.mark_reaction_ready!
      @reaction_ready = true
      @reaction_ready_at = Time.now
    end

    def self.clear_reaction_ready!
      @reaction_ready = false
      @reaction_ready_at = nil
      @offered_reaction = nil
    end

    def self.offered_reaction
      reaction_ready? ? @offered_reaction : nil
    end

    def self.offered_reaction?(name)
      return false unless reaction_ready?
      return true if @offered_reaction.nil?

      @offered_reaction == name.to_s.downcase.gsub(/\s+/, '')
    end

    def self.handle_line(line)
      track_attack_roll(line)
      pattern = reaction_pattern
      return line unless enabled? && pattern

      cleaned = line.gsub(/<[^>]*>/, '').strip
      if cleaned =~ pattern
        mark_reaction_ready!
        @offered_reaction = Regexp.last_match(1).to_s.downcase.gsub(/\s+/, '')
      end
      line
    end

    def self.install_reaction_hook!
      return unless enabled? && reaction_pattern
      return unless defined?(DownstreamHook)
      return if DownstreamHook.list.include?('shiva_warrior_reaction')

      DownstreamHook.add('shiva_warrior_reaction', ->(line) { handle_line(line) })
    end

    OVEREXERT_RE = Regexp.union(
      /loud \*POP\* come from your muscles/i,
      /muscles ache much too badly/i,
      /overexert/i,
      /pushed yourself too far/i
    ).freeze

    def self.note_overexertion!
      @overexerted_until = Time.now + 600
    end

    def self.overexerted?
      return true if effects_overexerted?
      return true if Time.now < @overexerted_until

      Char.stamina.to_i <= 0
    end

    def self.effects_overexerted?
      defined?(Effects::Debuffs) && Effects::Debuffs.respond_to?(:active?) && Effects::Debuffs.active?('Overexerted')
    end

    def self.capture_lines(cmd, stop_re, timeout = 3.5)
      lines = []
      deadline = Time.now + timeout
      clear
      put cmd
      loop do
        break if Time.now >= deadline

        line = get?
        next if line.nil?

        lines << line
        break if line =~ stop_re
      end
      lines
    end

    def self.attack_stance(danger)
      danger == :high ? config[:high_danger_attack_stance] : config[:safe_attack_stance]
    end

    def self.idle_stance(danger)
      danger == :high ? config[:high_danger_idle_stance] : config[:idle_stance]
    end

    def self.enter_attack_stance(danger)
      stance = attack_stance(danger)
      return if stance.nil? || stance.empty? || stance.to_s == 'none'
      return if checkstance.to_s.downcase == stance.to_s.downcase

      put "stance #{stance}"
    end

    def self.restore_idle_stance(danger)
      stance = idle_stance(danger)
      return if stance.nil? || stance.empty? || stance.to_s == 'none'
      return if checkstance.to_s.downcase == stance.to_s.downcase

      put "stance #{stance}"
    end

    def self.perform_stamina_attack(_foe, cmd, env:)
      d = danger(env.foes)
      enter_attack_stance(d)
      lines = capture_lines(cmd, /Roundtime:/i)
      restore_idle_stance(d)
      note_overexertion! if lines.any? { |l| l =~ OVEREXERT_RE }
      lines
    end
  end
end

Shiva::Warrior.install_reaction_hook!

if defined?(DownstreamHook)
  Shiva::Hook.register("warrior_rolls") { |line| Shiva::Warrior.track_attack_roll(line) }
end
