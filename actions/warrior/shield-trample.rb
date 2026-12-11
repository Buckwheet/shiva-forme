module Shiva
  class WarriorShieldTrample < Action
    def self.role
      :disabler
    end

    def priority
      16
    end

    def spec_rank
      shield_rank = (defined?(Shield) && Shield.respond_to?(:trample) && Shield.trample.to_i) || 0
      cman_rank = (defined?(CMan) && CMan.respond_to?(:shield_trample) && CMan.shield_trample.to_i) || 0
      [shield_rank, cman_rank].max
    end

    def available?(foe)
      Warrior.enabled? and
      not Warrior.overexerted? and
      Warrior.config[:use_shield_trample] and
      spec_rank > 0 and
      not foe.nil? and
      Warrior.upright?(foe) and
      Warrior.can_afford?(:shield_trample, buffer: Warrior.config[:high_budget_buffer]) and
      not Effects::Cooldowns.active?("Shield Trample")
    end

    def apply(foe)
      Warrior.perform_stamina_attack(foe, "shield trample ##{foe.id}", env: self.env)
    end
  end
end
