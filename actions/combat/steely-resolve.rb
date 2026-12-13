module Shiva
  class SteelyResolve < Action
    def priority
      9
    end

    def available?(_foe)
      defined?(Shiva::Warrior) && Shiva::Warrior.respond_to?(:danger) &&
        Shiva::Warrior.danger(self.env.foes) == :high and
        not (defined?(Effects::Buffs) && Effects::Buffs.respond_to?(:active?) && Effects::Buffs.active?("Tower Shield"))
    end

    def apply(_foe)
      Stance.offensive
      Shield.use("steely_resolve")
      Timer.await()
    end
  end
end
