module Shiva
  class WarriorDisarm < Action
    def priority
      18
    end

    def available?(foe)
      Warrior.enabled? and
      not Warrior.overexerted? and
      not foe.nil? and
      Warrior.disarmable?(foe) and
      Warrior.upright?(foe) and
      Warrior.can_afford?(:disarm) and
      not Effects::Cooldowns.active?("Disarm")
    end

    def apply(foe)
      Warrior.perform_stamina_attack(foe, "cman disarm ##{foe.id}", env: self.env)
    end
  end
end
