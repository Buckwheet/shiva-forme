module Shiva
  class StaggeringBlow < Action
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
        defined?(CMan) && CMan.available?("staggering_blow", target: "#{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("staggering_blow", "#{foe.id}")
      Timer.await()
    end
  end
end
