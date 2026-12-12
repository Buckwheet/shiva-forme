module Shiva
  class UnearthlyChains < Action
    def priority
      9
    end

    def live_foes
      self.env.foes.reject { |f| f.dead? or f.gone? }
    end

    def cooldown
      Shiva::Gemstones.cooldown_seconds("unearthchains") || 180
    end

    def available?
      Shiva::Gemstones.equipped?("unearthchains") and
        live_foes.size >= 1 and
        (Time.now - (Shiva::Gemstones.last_use("unearthchains") || Time.at(0))) >= cooldown
    end

    def apply
      Shiva::Gemstones.activate("unearthchains")
    end
  end
end
