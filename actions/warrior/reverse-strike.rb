module Shiva
  class WarriorReverseStrike < Action
    def priority
      2
    end

    def available?(foe)
      Warrior.enabled? and
      Warrior.reaction_ready? and
      Warrior.config[:weapon_mode] == :thw and
      not foe.nil?
    end

    def apply(foe)
      fput "weapon reversestrike #{foe.id}"
    end
  end
end
