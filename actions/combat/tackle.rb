module Shiva
  class Tackle < Action
    def self.role
      :disabler
    end

    def priority(foe)
      defined?(Shiva::Warrior) && Shiva::Warrior.walled?(foe) ? 1 : 4
    end

    def available?(foe)
      not foe.nil? and
      foe.status.empty? and
      not self.flying?(foe) and
      foe.tall? and
      not self.env.seen.include?(foe.id) and
      CMan.feint > 3 and
      (not defined?(Shiva::Warrior) or not Shiva::Warrior.enabled? or Shiva::Warrior.prefer?(foe, self.env.foes)) and
      checkstamina > 20
    end

    def flying?(foe)
      foe.status.include?(:flying) or foe.status.include?("flying") or (defined?(Creature) and Creature.flying_id?(foe.id))
    end

    def tackle(foe)
      Timer.await() if checkrt > 5
      Stance.offensive
      fput "cman tackle #%s" % foe.id
    end

    def apply(foe)
      self.tackle foe
      self.env.seen << foe.id
    end
  end
end