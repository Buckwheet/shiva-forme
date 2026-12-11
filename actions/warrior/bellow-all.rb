module Shiva
  class WarriorBellowAll < Action
    def self.role
      :disabler
    end

    def priority
      12
    end

    def available?(_foe)
      Warrior.enabled? and
      not Warrior.overexerted? and
      Warrior.upright_count(self.env.foes) >= Warrior.config[:bellow_all_min_upright] and
      Warrior.can_afford?(:bellow_all, buffer: Warrior.config[:high_budget_buffer]) and
      not Effects::Cooldowns.active?("Bellow")
    end

    def apply(_foe)
      lines = Warrior.capture_lines('warcry bellow all', /Roundtime:/i)
      Warrior.note_overexertion! if lines.any? { |l| l =~ Warrior::OVEREXERT_RE }
    end
  end
end
