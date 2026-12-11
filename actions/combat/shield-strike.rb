module Shiva
  class ShieldStrike < Action
    def priority
      12
    end

    def initialize(*args)
      super
      @last_used = Time.at(0)
    end

    def available?(foe)
      not foe.nil? and
      Shield.respond_to?(:strike) and
      Shield.strike > 0 and
      checkstamina > 15 and
      (Time.now - @last_used) > 15
    end

    def apply(foe)
      @last_used = Time.now
      fput "shield strike #%s" % foe.id
    end
  end
end
