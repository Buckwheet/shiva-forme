module Shiva
  class ShieldCharge < Action
    def priority
      28
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        defined?(Shield) && Shield.available?("shield_charge", target: "#{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      Shield.use("shield_charge", "#{foe.id}")
      Timer.await()
    end
  end
end
