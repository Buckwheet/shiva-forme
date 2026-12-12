require "set" # rubocop:disable Lint/RedundantRequireStatement
module Shiva
  module Gemstones
    MNEMONICS = {} unless defined?(MNEMONICS)

    @state = nil
    @unusable = Set.new unless defined?(@unusable)

    class << self
      def parse(lines)
        lines = lines.is_a?(Array) ? lines : lines.to_s.lines.to_a
        unlocked = lines.any? { |l| l =~ /Gemstone \d+:/ } || !lines.any? { |l| l =~ /not yet unlocked/ }
        gems = []
        current = nil
        lines.each do |line|
          line = line.chomp
          if line =~ /^Gemstone (\d+): (.+?)((?: \([^)]*\))*)\s*$/
            current = {
              index: $1.to_i,
              name: $2.strip,
              equipped: $3.to_s.downcase.include?("(equipped)"),
              properties: []
            }
            gems << current
            unlocked = true
          elsif current && line =~ /^\s+\* (.+?)(?: \(Rank (\d+) of (\d+)\))?\s*$/
            current[:properties] << {
              name: $1.strip,
              rank: $2 ? $2.to_i : nil,
              max: $3 ? $3.to_i : nil
            }
          end
        end
        if gems.empty? && lines.any? { |l| l =~ /You have not yet unlocked Gemstones/ }
          unlocked = false
        end
        { unlocked: unlocked, gems: gems }
      end

      def load!(lines)
        @state = parse(lines)
        @state
      end

      def reset!
        @state = nil
        @unusable = Set.new
      end

      def state
        @state
      end

      def unlocked?
        @state ? @state[:unlocked] : false
      end

      def equipped_properties
        return [] unless @state
        @state[:gems].select { |g| g[:equipped] }
                     .flat_map { |g| g[:properties].map { |p| p[:name] } }
      end

      def name_for(mnemonic)
        MNEMONICS[mnemonic.to_s.downcase]
      end

      def equipped?(name_or_mnemonic)
        return false unless @state && @state[:unlocked]
        key = name_or_mnemonic.to_s.downcase
        resolved = MNEMONICS[key] || name_for(key) || key
        return false if @unusable.include?(resolved) || @unusable.include?(key)
        equipped_properties.any? { |p| p.downcase == resolved }
      end

      def rank(name)
        return nil unless @state
        key = name.to_s.downcase
        @state[:gems].each do |g|
          g[:properties].each do |p|
            return p[:rank] if p[:name].downcase == key
          end
        end
        nil
      end

      def refresh!
        return unless defined?(Lich::Util) && Lich::Util.respond_to?(:quiet_command)
        lines = Lich::Util.quiet_command("gem list all", /^Gemstone \d+:|You have not yet unlocked Gemstones/, /^See GEM SLOTS|You have not yet unlocked/)
        load!(lines) if lines
      rescue StandardError
        nil
      end

      def mark_unusable(name)
        @unusable ||= Set.new
        @unusable << name.to_s.downcase
      end

      def unusable?(name)
        (@unusable || Set.new).include?(name.to_s.downcase)
      end

      def classify_reply(text)
        return :none if text.nil?
        t = text.to_s
        return :not_equipped if t.include?("You don't have that property equipped")
        return :not_activated if t =~ /is not an activated property/
        return :locked if t =~ /not yet unlocked Gemstones/
        return :cooldown if t =~ /isn't ready yet|not ready|cooldown/i
        :unknown
      end
    end
  end
end
