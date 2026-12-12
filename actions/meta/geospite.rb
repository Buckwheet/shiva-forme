module Shiva
  class Geospite < Action
    def priority
      8
    end

    def live_foes
      self.env.foes.reject { |f| f.dead? or f.gone? }
    end

    def cooldown
      Shiva::Gemstones.cooldown_seconds("geospite") || 180
    end

    def available?
      Shiva::Gemstones.equipped?("geospite") and
        live_foes.size >= 2 and
        (Time.now - (Shiva::Gemstones.last_use("geospite") || Time.at(0))) >= cooldown
    end

    def apply
      Shiva::Gemstones.activate("geospite")
    end
  end
end
