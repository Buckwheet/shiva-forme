require_relative "hook"
module Shiva
  module CreatureTraits
    @shield = {}
    @weapon = {}

    def self.shield?(name)
      !!@shield[name]
    end

    def self.weapon?(name)
      !!@weapon[name]
    end

    def self.reset!
      @shield = {}
      @weapon = {}
    end

    def self.record(line)
      line = line.to_s
      if (m = line.match(/(.+?) blocks .*? with (?:his|her|its) .+?!/i))
        @shield[creature_name(m[1])] = true
      elsif (m = line.match(/(.+?) parries .*? with (?:his|her|its) [^.!?]+/i))
        @weapon[creature_name(m[1])] = true
      elsif (m = line.match(/(.+?) (?:swings|thrusts|slashes) a [^.!?]+/i))
        @weapon[creature_name(m[1])] = true
      end
      line
    end

    def self.creature_name(prefix)
      prefix = prefix.split(",").last.strip
      prefix.sub(/^(?:a|an|the)\s+/i, "")
    end

    def self.init!
      Shiva::Hook.register("creature_traits") do |line|
        record(line)
        line
      end
    end
  end
end

Shiva::CreatureTraits.init! if defined?(DownstreamHook)
