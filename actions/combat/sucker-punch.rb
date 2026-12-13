module Shiva
  class SuckerPunch < Action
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
        defined?(CMan) && CMan.available?("sucker_punch", target: "#{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("sucker_punch", "#{foe.id}")
      Timer.await()
    end
  end
end
