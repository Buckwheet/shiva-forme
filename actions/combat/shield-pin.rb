module Shiva
  class ShieldPin < Action
    def priority
      30
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        defined?(Shield) && Shield.available?("shield_pin", target: "#{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      Shield.use("shield_pin", "#{foe.id}")
      Timer.await()
    end
  end
end
