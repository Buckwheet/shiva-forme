module Shiva
  class WarriorFury < Action
    def priority
      15
    end

    def available?(foe)
      Warrior.enabled? and
      not Warrior.overexerted? and
      Warrior.config[:enable_fury] and
      not foe.nil? and
      not Warrior.buff_active?("Enhance Constitution") and
      Warrior.can_afford?(:fury, buffer: Warrior.config[:high_budget_buffer]) and
      not Effects::Cooldowns.active?("Fury")
    end

    def apply(foe)
      Warrior.perform_stamina_attack(foe, "weapon fury ##{foe.id}", env: self.env)
    end
  end
end
