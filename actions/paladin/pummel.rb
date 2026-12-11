module Shiva
  class PaladinPummel < Action
    def priority
      70
    end

    def available?(foe)
      return false unless Shiva::Paladin.enabled?
      return false unless foe
      return false unless Shiva::Paladin.config[:mode] == "hybrid"
      return false unless Shiva::Paladin.ok_stam?
      return false unless Shiva::Paladin.ready?("Pummel", :last_pummel, Shiva::Paladin::PUMMEL_CD)
      state = Shiva::Paladin.state
      !state[:active] || state[:swings] <= 2
    end

    def apply(foe)
      waitrt?
      fput "weapon pummel ##{foe.id}"
      Shiva::Paladin.state[:last_pummel] = Time.now
      if Shiva::Paladin.state[:active]
        Shiva::Paladin.state[:swings] += 1
      end
    end
  end
end
