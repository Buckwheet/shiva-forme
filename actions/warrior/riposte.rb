module Shiva
  class WarriorRiposte < Action
    def priority
      1
    end

    def available?(foe)
      Warrior.enabled? and
      Warrior.reaction_ready? and
      Warrior.config[:weapon_mode] != :thw and
      not foe.nil?
    end

    def apply(foe)
      fput "weapon riposte #{foe.id}"
    end
  end
end
