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
      foe, cmd = Shiva::Paladin.resolve_live_target(foe, "feat chastise ##{foe.id}", self.env.foes)
      return if foe.nil?

      Shiva::Paladin.enter_attack_stance
      lines = Shiva::Paladin.execute_and_capture(cmd, Shiva::Paladin::STOP_RE, 3.5)
      executed = lines.any? { |l| l =~ /Roundtime:|assault complete/i }
      Shiva::Paladin.state[:last_chastise] = Time.now if executed
      Shiva::Paladin.sync_state_from_lines(lines)
      if Shiva::Paladin.state[:active]
        Shiva::Paladin.state[:swings] += Shiva::Paladin.count_own_swings(lines)
      end
      waitrt?
      Shiva::Paladin.restore_defend_stance
    end
  end
end
