module Shiva
  class PaladinRejuvenation < Action
    def priority
      10
    end

    def available?(_foe)
      return false unless Shiva::Paladin.enabled?
      cfg = Shiva::Paladin.config
      return false unless Char.stamina <= cfg[:rejuv_stam]
      spell = Spell[1607]
      return false unless spell.known?
      return false if spell.respond_to?(:affordable?) && !spell.affordable?
      Shiva::Paladin.ready?("Rejuvenation", :last_rejuv, Shiva::Paladin::REJUV_CD)
    end

    def apply(_foe)
      waitrt?
      stance = Shiva::Paladin.config[:defend_stance]
      unless stance.nil? || stance.empty? || stance == "none" || checkstance.to_s.downcase == stance
        put "stance #{stance}"
      end
      Spell[1607].cast
      Shiva::Paladin.state[:last_rejuv] = Time.now
    end
  end
end
