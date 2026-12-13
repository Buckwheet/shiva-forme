module Shiva
  class TrueStrike < Action
    def priority
      45
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        defined?(CMan) && CMan.available?("true_strike", target: "##{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("true_strike", "##{foe.id}")
      Timer.await()
    end
  end
end
