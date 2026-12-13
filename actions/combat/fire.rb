module Shiva
  class Fire < Action
    def priority
      80
    end


    def available?(foe)
      not foe.nil? and
      Tactic.ranged?
    end

    def flying?(foe)
      foe.status.include?(:flying) or foe.status.include?("flying") or (defined?(Creature) and Creature.flying_id?(foe.id))
    end

    def shoot(foe)
      Timer.await()
      Stance.offensive
      foe.fire()
      Char.aim foe.kill_shot Aiming.lookup(foe) unless foe.dead? or foe.gone? or self.flying?(foe)
    end

    def apply(foe)
      Log.out("{foe=%s, level=%s}" % [foe.name, foe.level], label: %i(foe))
      return self.shoot foe
    end
  end
end