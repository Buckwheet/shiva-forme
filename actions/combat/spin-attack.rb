module Shiva
  class SpinAttack < Action
    def priority
      45
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        defined?(CMan) && CMan.available?("spin_attack", target: "##{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("spin_attack", "##{foe.id}")
      Timer.await()
    end
  end
end
