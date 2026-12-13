module Shiva
  class SunderShield < Action
    def priority
      20
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        defined?(Shiva::Warrior) && Shiva::Warrior.respond_to?(:sunderable?) && Shiva::Warrior.sunderable?(foe) and
        defined?(CMan) && CMan.available?("sunder_shield", target: "##{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      CMan.use("sunder_shield", "##{foe.id}")
      Timer.await()
    end
  end
end
