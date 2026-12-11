module Shiva
  class WarcryShout < Action
    def priority
      6
    end

    def initialize(*args)
      super
      @last_used = Time.at(0)
    end

    def available?
      not Effects::Buffs.active?("Warcry Shout") and
      not Effects::Buffs.active?("Shout") and
      checkstamina > 25 and
      (self.env.foes.size >= 2 or (Time.now - @last_used) > 25)
    end

    def apply
      @last_used = Time.now
      fput "warcry shout"
    end
  end
end
