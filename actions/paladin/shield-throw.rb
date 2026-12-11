module Shiva
  class PaladinShieldThrow < Action
    def self.role
      :disabler
    end

    def priority
      30
    end

    def available?(foe)
      return false unless Shiva::Paladin.enabled?
      return false unless foe
      return false unless self.env.foes.size >= 2
      return false unless Shiva::Paladin.ok_stam?
      Shiva::Paladin.ready?("Shield Throw", :last_throw, Shiva::Paladin::SHORT_CD)
    end

    def apply(foe)
      waitrt?
      fput "shield throw ##{foe.id}"
      Shiva::Paladin.state[:last_throw] = Time.now
    end
  end
end
