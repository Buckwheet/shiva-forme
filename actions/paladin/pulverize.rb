module Shiva
  class PaladinPulverize < Action
    def priority
      50
    end

    def available?(foe)
      return false unless Shiva::Paladin.enabled?
      return false unless foe
      return false unless Shiva::Paladin.config[:mode] == "hybrid"
      return false unless self.env.foes.size >= 2
      return false unless Shiva::Paladin.ok_stam?
      return false unless Shiva::Paladin.ready?("Pulverize", :last_pulverize, Shiva::Paladin::SHORT_CD)
      state = Shiva::Paladin.state
      !state[:active] || state[:swings] <= 2
    end

    def apply(foe)
      waitrt?
      fput "weapon pulverize ##{foe.id}"
      Shiva::Paladin.state[:last_pulverize] = Time.now
      if Shiva::Paladin.state[:active]
        Shiva::Paladin.state[:swings] += 1
      end
    end
  end
end
