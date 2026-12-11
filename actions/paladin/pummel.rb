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
      foe, cmd = Shiva::Paladin.resolve_live_target(foe, "weapon pummel ##{foe.id}", self.env.foes)
      return if foe.nil?

      Shiva::Paladin.enter_attack_stance
      lines = Shiva::Paladin.execute_and_capture(cmd, Shiva::Paladin::PUMMEL_STOP_RE, 6.5)
      executed = lines.any? { |l| l =~ /Roundtime:|assault complete/i }
      Shiva::Paladin.state[:last_pummel] = Time.now if executed
      Shiva::Paladin.sync_state_from_lines(lines)
      if Shiva::Paladin.state[:active]
        Shiva::Paladin.state[:swings] += Shiva::Paladin.count_own_swings(lines)
      end
      waitrt?
      Shiva::Paladin.restore_defend_stance
    end
  end
end
