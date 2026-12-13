module Shiva
  class TwinHammerfists < Action
    def priority
      24
    end

    def available?(foe)
      not foe.nil? and
        not foe.dead? and
        not Shiva.marked_dead?(foe.id) and
        foe.status.to_s !~ /prone|sleeping|stunned|webbed|frozen|kneeling|sitting|rooted|knocked|down|disabled/i and
        defined?(Weapon) && Weapon.available?("twin_hammerfists", target: "#{foe.id}")
    end

    def apply(foe)
      Stance.offensive
      Weapon.use("twin_hammerfists", "#{foe.id}")
      Timer.await()
    end
  end
end
