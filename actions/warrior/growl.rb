module Shiva
  class WarriorGrowl < Action
    def priority
      30
    end

    def available?(foe)
      Warrior.enabled? and
      not Warrior.overexerted? and
      not foe.nil? and
      not Warrior.can_afford?(:cripple) and
      Warrior.can_afford?(:growl, buffer: Warrior.config[:emergency_floor]) and
      not Effects::Cooldowns.active?("Growl")
    end

    def apply(foe)
      fput "warcry growl #{foe.id}"
    end
  end
end
