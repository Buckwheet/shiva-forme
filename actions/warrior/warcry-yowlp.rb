module Shiva
  class WarriorWarcryYowlp < Action
    def priority
      10
    end

    def available?(_foe)
      Warrior.enabled? and
      not Warrior.overexerted? and
      not Warrior.buff_active?("Yowlp") and
      Warrior.can_afford?(:yowlp) and
      not Effects::Cooldowns.active?("Yowlp")
    end

    def apply(_foe)
      fput "warcry yowlp"
    end
  end
end
