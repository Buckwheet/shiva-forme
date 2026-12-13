module Shiva
  class Haymaker < Action
    def self.role
      :disabler
    end

    def priority
      22
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        foe.status.empty? and
        defined?(CMan) && CMan.available?("haymaker", target: "#{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("haymaker", "#{foe.id}")
      Timer.await()
    end
  end
end
