module Shiva
  class WarriorReverseStrike < Action
    def priority
      2
    end

    def available?(foe)
      Warrior.enabled? and
      Warrior.offered_reaction?("reverse strike") and
      Warrior.config[:weapon_mode] == :thw and
      not foe.nil?
    end

    def apply(foe)
      Warrior.clear_reaction_ready!
      fput "weapon reversestrike ##{foe.id}"
    end
  end
end
