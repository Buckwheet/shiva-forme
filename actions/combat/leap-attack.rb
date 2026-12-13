module Shiva
  class LeapAttack < Action
    def priority
      15
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        flying?(foe) and
        defined?(CMan) && CMan.available?("leap_attack", target: "##{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("leap_attack", "##{foe.id}")
      Timer.await()
    end

    private

    def flying?(foe)
      if foe.respond_to?(:flying?)
        foe.flying?
      else
        foe.status.include?(:flying) || foe.status.include?("flying")
      end
    end
  end
end
