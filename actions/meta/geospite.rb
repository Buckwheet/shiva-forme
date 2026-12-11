module Shiva
  class Geospite < Action
    def priority
      8
    end

    def initialize(*args)
      super
      @last_used = Time.at(0)
      @last_failure = Time.at(0)
    end

    def live_foes
      self.env.foes.reject {|f| f.dead? or f.gone? }
    end

    def available?
      live_foes.size >= 2 and
      (Time.now - @last_used) > 60 and
      (Time.now - @last_failure) > 60
    end

    def apply
      result = dothistimeout("gemstone activate geospite", 2,
        /fail to find a target|isn't ready yet|Roundtime|Cast Roundtime/)
      @last_used = Time.now
      @last_failure = Time.now if result.to_s =~ /isn't ready yet/
    end
  end
end
