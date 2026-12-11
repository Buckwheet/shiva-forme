# frozen_string_literal: true

require 'set'

module Shiva
  class TangleWeed < Action
    def priority
      15
    end

    def foe_down?(foe)
      foe.status.any? { |s| s.to_s =~ /prone|lying|knocked|down/i }
    end

    def available?(foe)
      !foe.nil? &&
        Spell[610].known? &&
        Spell[610].affordable? &&
        foe_down?(foe) &&
        !weeded_ids.include?(foe.id)
    end

    def apply(foe)
      waitcastrt?
      Spell[610].cast(format('#%<id>s', id: foe.id))
      weeded_ids << foe.id
    end

    private

    def weeded_ids
      @weeded_ids ||= Set.new
    end
  end
end
