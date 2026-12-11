module Shiva
  class PaladinHurl < Action
    def priority
      90
    end

    def available?(foe)
      return false unless Shiva::Paladin.enabled?
      return false unless foe
      true
    end

    def apply(foe)
      waitrt?
      fput "hurl ##{foe.id}"
      if Shiva::Paladin.state[:active]
        Shiva::Paladin.state[:swings] += 1
      end
    end
  end
end
