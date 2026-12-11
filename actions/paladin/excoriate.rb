module Shiva
  class PaladinExcoriate < Action
    def priority
      80
    end

    def available?(foe)
      return false unless Shiva::Paladin.enabled?
      return false unless Shiva::Paladin.config[:excoriate]
      return false unless foe
      return false if Shiva::Paladin.overexerted?
      return false unless Char.stamina >= 25
      return false unless Shiva::Paladin.mana >= 20
      Shiva::Paladin.ready?("Excoriate", :last_excoriate, Shiva::Paladin::SHORT_CD)
    end

    def apply(foe)
      waitrt?
      fput "feat excoriate ##{foe.id}"
      Shiva::Paladin.state[:last_excoriate] = Time.now
    end
  end
end
