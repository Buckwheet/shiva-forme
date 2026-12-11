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
      dry_run: false,
      reaction_prompt: nil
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

    def self.overexerted?
      return true if defined?(Effects::Debuffs) && Effects::Debuffs.respond_to?(:active?) && Effects::Debuffs.active?('Overexerted')

      Char.stamina.to_i <= 0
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
      upright = live.select { |f| upright?(f) }
      (upright.empty? ? live : upright).max_by { |f| score_foe(f) }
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

      DISARMABLE_PATTERNS.any? { |pat| foe.name =~ pat }
    end

    def self.ethereal?(foe)
      ETHEREAL_PATTERNS.any? { |pat| foe.name =~ pat }
    end

    def self.buff_active?(name)
      defined?(Effects::Buffs) && Effects::Buffs.respond_to?(:active?) && Effects::Buffs.active?(name)
    end

    def self.reaction_pattern
      pattern = config[:reaction_prompt]
      pattern.to_s.empty? ? nil : pattern
    end

    def self.reaction_ready?
      !reaction_pattern.nil? && @reaction_ready == true
    end

    def self.mark_reaction_ready!
      @reaction_ready = true
    end

    def self.clear_reaction_ready!
      @reaction_ready = false
    end
  end
end
