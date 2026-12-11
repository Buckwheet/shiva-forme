module Shiva
  class ShieldThrow < Action
    def self.role
      :disabler
    end

    def priority
      4
    end

    

    def available?(foe)
      checkrt < 1 and
      not Effects::Debuffs.active?("Jaws") and
      not foe.nil? and
      not Effects::Cooldowns.active?("Shield Throw") and
      not Effects::Debuffs.active?("Sunder Shield") and
      checkstamina > 80 and
      not hidden? and
      self.env.foes.size > 1 and
      Tactic.shield? and
      %w(Warrior Rogue).include?(Char.prof)
    end

    def shield_throw(foe)
      Timer.await() if checkrt > 5
      Stance.offensive
      fput "symbol of sleep" if Spell["Symbol of Sleep"].known?
      fput "shield throw"
    end

    def apply(foe)
      return self.shield_throw foe
    end
  end
end