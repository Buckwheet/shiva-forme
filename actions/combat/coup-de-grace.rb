module Shiva
  class CoupDeGrace < Action
    def priority
      10
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        defined?(CMan) && CMan.coup_ready?("##{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("coup_de_grace", "##{foe.id}")
      Timer.await()
    end
  end
end
