module Shiva
  class WarriorOverpower < Action
    def priority
      1
    end

    def available?(foe)
      Warrior.enabled? and
      Warrior.offered_reaction?("overpower") and
      Warrior.config[:weapon_mode] == :thw and
      not foe.nil?
    end

    def apply(foe)
      Warrior.clear_reaction_ready!
      fput "weapon overpower ##{foe.id}"
    end
  end
end
