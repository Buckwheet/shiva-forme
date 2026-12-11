module Shiva
  class PaladinEtherealString < Action
    def priority
      40
    end

    def available?(_foe)
      return false unless Shiva::Paladin.enabled?
      state = Shiva::Paladin.state
      if state[:active]
        state[:swings] >= Shiva::Paladin.config[:max_cycle] || !Shiva::Paladin.can_run_string?
      else
        Shiva::Paladin.can_run_string?
      end
    end

    def apply(_foe)
      state = Shiva::Paladin.state
      if state[:active] && state[:swings] >= Shiva::Paladin.config[:max_cycle]
        Shiva::Paladin.reset_if_capped
      elsif state[:active] && !Shiva::Paladin.can_run_string?
        Shiva::Paladin.deactivate_string
      elsif !state[:active] && Shiva::Paladin.can_run_string?
        Shiva::Paladin.activate_string
      end
    end
  end
end
