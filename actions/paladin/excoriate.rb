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
      foe, cmd = Shiva::Paladin.resolve_live_target(foe, "feat excoriate ##{foe.id}", self.env.foes)
      return if foe.nil?

      Shiva::Paladin.enter_attack_stance
      lines = Shiva::Paladin.execute_and_capture(cmd, Shiva::Paladin::STOP_RE, 3.5)
      executed = lines.any? { |l| l =~ /Roundtime:|assault complete/i }
      Shiva::Paladin.state[:last_excoriate] = Time.now if executed
      Shiva::Paladin.sync_state_from_lines(lines)
      if Shiva::Paladin.state[:active]
        Shiva::Paladin.state[:swings] += Shiva::Paladin.count_own_swings(lines)
      end
      waitrt?
      Shiva::Paladin.restore_defend_stance
    end
  end
end
