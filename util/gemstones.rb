require "set" # rubocop:disable Lint/RedundantRequireStatement
module Shiva
  module Gemstones
    MNEMONICS = {} unless defined?(MNEMONICS)

    @state = nil
    @unusable = Set.new unless defined?(@unusable)
    @last_use = {} unless defined?(@last_use)
    @system_unusable = false unless defined?(@system_unusable)
    @refresh_attempted = false unless defined?(@refresh_attempted)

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
        @last_use = {}
        @system_unusable = false
        @refresh_attempted = false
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

      def table
        @table ||= begin
          path = File.join(File.expand_path("..", __dir__), "data", "gemstones.psv")
          File.readlines(path).map { |l| l.strip }.reject { |l| l.empty? || l.start_with?("#") }.map do |line|
            name, mnemonic, rarity, type, cooldown, tiered, combat = line.split("|", -1)
            {
              name: name,
              mnemonic: mnemonic,
              rarity: rarity,
              type: type,
              cooldown: cooldown.to_s,
              tiered: tiered.to_s.strip.upcase == "Y",
              combat: combat.to_s
            }
          end
        end
      end

      def info(name_or_mnemonic)
        key = name_or_mnemonic.to_s.downcase
        table.find { |g| g[:name].downcase == key || g[:mnemonic].downcase == key }
      end

      def activated?(x)
        entry = info(x)
        entry && %w[activated hybrid].include?(entry[:type].to_s.downcase) ? true : false
      end

      def cooldown_seconds(x, rank = nil)
        entry = info(x)
        return nil unless entry
        raw = entry[:cooldown].to_s.strip
        return nil if raw.empty?
        parts = raw.split("/")
        idx = rank.nil? ? 0 : [[rank.to_i - 1, 0].max, parts.length - 1].min
        parse_cooldown(parts[idx])
      end

      def parse_cooldown(str)
        s = str.to_s.strip
        return nil if s.empty?
        m = s.match(/^(\d+)([smhd])$/i)
        return nil unless m
        n = m[1].to_i
        case m[2].downcase
        when "s" then n
        when "m" then n * 60
        when "h" then n * 3600
        when "d" then n * 86400
        end
      end

      def name_for(mnemonic)
        entry = info(mnemonic)
        entry ? entry[:name] : nil
      end

      def equipped?(name_or_mnemonic)
        if @state.nil? && !@refresh_attempted
          @refresh_attempted = true
          refresh!
        end
        return false if @system_unusable
        return false unless @state && @state[:unlocked]
        key = name_or_mnemonic.to_s.downcase
        resolved = (MNEMONICS[key] || name_for(key) || key).to_s.downcase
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

      def last_use(mnemonic)
        @last_use[mnemonic.to_s.downcase]
      end

      def activate(mnemonic)
        key = mnemonic.to_s.downcase
        result = dothistimeout(
          "gemstone activate #{key}", 3,
          /You don't have that property equipped|is not an activated property|not yet unlocked Gemstones|isn't ready yet|Roundtime|Cast Roundtime/
        )
        if result.to_s =~ /Roundtime/
          @last_use[key] = Time.now
          return :ok
        end
        cls = classify_reply(result)
        if %i[not_equipped not_activated locked].include?(cls)
          mark_unusable(key)
          @system_unusable = true if cls == :locked
        end
        cls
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
