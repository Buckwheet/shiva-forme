module Shiva
  class PaladinChastise < Action
    def priority
      60
    end

    def available?(foe)
      return false unless Shiva::Paladin.enabled?
      return false unless foe
      return false unless Shiva::Paladin.config[:mode] == "hybrid"
      return false unless Shiva::Paladin.ok_stam?
      Shiva::Paladin.ready?("Chastise", :last_chastise, Shiva::Paladin::SHORT_CD)
    end

    def apply(foe)
      waitrt?
      fput "feat chastise ##{foe.id}"
      Shiva::Paladin.state[:last_chastise] = Time.now
      if Shiva::Paladin.state[:active]
        Shiva::Paladin.state[:swings] += 1
      end
    end
  end
end
