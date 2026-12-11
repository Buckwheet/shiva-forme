module Shiva
  class WarriorBellowSingle < Action
    def self.role
      :disabler
    end

    def priority
      8
    end

    def available?(foe)
      Warrior.enabled? and
      not Warrior.overexerted? and
      not foe.nil? and
      foe.name =~ /grim gigas skald/i and
      Warrior.upright?(foe) and
      Warrior.can_afford?(:bellow_single) and
      not Effects::Cooldowns.active?("Bellow")
    end

    def apply(foe)
      fput "warcry bellow #{foe.id}"
    end
  end
end
