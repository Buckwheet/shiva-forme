module Shiva
  class PaladinShieldTrample < Action
    def self.role
      :disabler
    end

    def priority
      20
    end

    def available?(foe)
      return false unless Shiva::Paladin.enabled?
      return false unless Shiva::Paladin.config[:trample]
      return false unless foe
      return false unless self.env.foes.size >= 2
      return false unless Shiva::Paladin.ok_stam?
      return false if foe.status.to_s =~ /prone|lying/i
      Shiva::Paladin.ready?("Shield Trample", :last_trample, Shiva::Paladin::SHORT_CD)
    end

    def apply(foe)
      waitrt?
      fput "shield trample ##{foe.id}"
      Shiva::Paladin.state[:last_trample] = Time.now
    end
  end
end
