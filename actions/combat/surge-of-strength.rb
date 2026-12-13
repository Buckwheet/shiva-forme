module Shiva
  class SurgeOfStrength < Action
    def priority
      8
    end

    def available?
      not Effects::Buffs.active?("Surge of Strength") and
        self.env.foes.size > 0
    end

    def apply
      Stance.offensive
      CMan.use("surge_of_strength")
      Timer.await()
    end
  end
end
