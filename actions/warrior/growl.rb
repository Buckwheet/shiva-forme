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
      lines = Warrior.capture_lines("warcry growl ##{foe.id}", /Roundtime:/i)
      Warrior.note_overexertion! if lines.any? { |l| l =~ Warrior::OVEREXERT_RE }
    end
  end
end
