module Shiva
  class GroinKick < Action
    def self.role
      :disabler
    end

    def priority
      26
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        foe.status.empty? and
        defined?(CMan) && CMan.available?("groin_kick", target: "#{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("groin_kick", "#{foe.id}")
      Timer.await()
    end
  end
end
