module Shiva
  class Dirtkick < Action
    def self.role
      :disabler
    end

    def priority
      24
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        foe.status.empty? and
        defined?(CMan) && CMan.available?("dirtkick", target: "#{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("dirtkick", "#{foe.id}")
      Timer.await()
    end
  end
end
