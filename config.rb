require 'toml-rb'
require 'pathname'

module Shiva
  module Config
    @dir = Pathname.new(DATA_DIR + "/shiva/config")

    def self.dir
      @dir
    end

    module Default
      Support = {
        healers: [],
        pickers: [],
      }

      EnvironsConfig = {
        drop: [],
      }

      WarriorConfig = {
        enabled: false,
        weapon_mode: :katar,
        enable_fury: true,
        enable_bearhug: false,
        enable_holler: false,
        enable_disarm: true,
        enable_berserk_break: true,
        use_shield_trample: false,
        use_shield_bash: false,
        use_shield_throw: false,
        reserve_floor: 25,
        high_budget_buffer: 45,
        emergency_floor: 5,
        aoe_min_upright: 2,
        bellow_all_min_upright: 2,
        safe_attack_stance: "offensive",
        high_danger_attack_stance: "advance",
        idle_stance: "guarded",
        high_danger_idle_stance: "defensive",
        pulse_seconds: 60,
        dry_run: false,
        reaction_prompt: nil,
      }

      PaladinConfig = {
        enabled: false,
        weapon_noun: "hammer",
        mode: "hybrid",
        attack_stance: "offensive",
        defend_stance: "defensive",
        max_cycle: 5,
        min_stam: 60,
        maneuver_stam: 75,
        min_mana: 50,
        rejuv_stam: 100,
        trample: false,
        excoriate: false,
        reset_mode: "raise",
      }

      Weapons = {
        ranged: nil,
        main: nil,
        shield: nil,
        offhand: nil,
        thrown: nil,
      }

      Combat = {
        weapons: {},
        flee: ['monstrosity'],
        armor: nil, 
      }

      Experience = {
        instant: 100,
        normal:  5,
      }

      Loot = {
        boost: true
      }

      Stockpile = {
        bots: [],
        gems: [],
        skins: [],
      }

      General = {
        town:      Room[Room.current.find_nearest_by_tag("town")].location,
        scripts:   [],
      }

      BountyConfig = {
        escort: [],
        boost: [],
      }

      All = {
        general:   General,
        combat:    Combat,
        support:   Support,
        stockpile: Stockpile,
        exp:       Experience,
        loot:      Loot,
        bounty:    BountyConfig,
        environs: EnvironsConfig,
        paladin: PaladinConfig,
        warrior: WarriorConfig,
      }
    end

    def self.file
      @dir.join(Char.name.downcase + ".toml")
    end

    def self.init!
      FileUtils.mkdir_p @dir
      File.delete(self.file) if Opts.reset && File.exist?(self.file)
      self.save(Default::All) unless File.exist?(self.file)
      self.load!
      self.show if Opts["debug"]
    end

    def self.save(hash)
      File.write self.file, TomlRB.dump(hash)
      self.load!
      Log.out("config updated -> #{@config}")
    end

    def self.show
      t = Terminal::Table.new
      @config.each {|key, value|
        if value.is_a?(Hash)
          value.each {|sub_key, sub_val|
            t << ["%s.%s" % [key, sub_key], sub_val]
          }
        else
          t << [key, value]
        end
      }
      _respond t
    end

    def self.load!
      Log.out("DEBUG: Loading config file: #{self.file}", label: :debug)
      if File.exist?(self.file)
         content = File.read(self.file)
         Log.out("DEBUG: Content start: #{content[0..50].inspect}", label: :debug)
      end
      @config = TomlRB.load_file(self.file, symbolize_keys: true)
    rescue => e
      Log.out("CRITICAL ERROR loading config: #{e.message}", label: :error)
      Log.out("Bad file path: #{self.file}", label: :error)
      raise e
    end

    def self.set(path, value)
      path = path.split(".")
      root = @config
      assignable_key = path.pop
      path.each {|k| root = root[k.to_sym] }
      root[assignable_key.to_sym] = value
      self.save(@config)
    end

    def self.get(path)
      path.to_s.split(".").reduce(@config) {|acc, k| acc[k.to_sym] }
    end

    def self.paladin
      @config[:paladin] || {}
    end

    def self.warrior
      @config[:warrior] || {}
    end

    def self.bounty_boost()
      self.get("bounty.boost")
    end

    def self.environs_drop()
      self.get("environs.drop") || []
    end

    def self.town()
      self.get("general.town")
    end

    def self.bases()
      self.get("general.bases")
    end

    def self.scripts
      self.get("general.scripts")
    end

    def self.pickers
      self.get("support.pickers")
    end

    def self.healers
      self.get("support.healers")
    end

    def self.flee
      self.get("combat.flee")
    end

    def self.uac
      (self.get("combat.uac") || []).map(&:to_sym)
    end

    def self.stockpile_bots
      self.get("stockpile.bots")
    end

    def self.gems
      self.get("stockpile.gems")
    end

    def self.exp
      self.get("exp.normal")
    end

    def self.axp
      self.get("exp.instant")
    end

    def self.escort()
      self.get("bounty.escort")
    end

    def self.bounty_allowed_list()
      (self.get("bounty.allowed") || []).to_a.map(&:to_sym)
    end

    def self.main_weapon
      self.get("combat.weapons.main")
    end

    def self.skinning_weapon
      self.get("combat.weapons.skinning")
    end

    def self.offhand_weapon
      self.get("combat.weapons.offhand")
    end

    def self.shield
      self.get("combat.weapons.shield")
    end

    def self.flee_count
      self.get("combat.flee_count") || nil
    end

    def self.armor
      self.get("combat.armor")
    end
    
    def self.briar_weapon
      self.get("combat.briar_weapon")
    end

    def self.brawling_weapon
      self.get("combat.brawling_weapon")
    end

    def self.brawl_tier3
      self.get("combat.brawl_tier3") || "kick"
    end

    def self.chain_spear
      self.get("combat.weapons.chain_spear") || nil
    end

    def self.ranged_weapon
      self.get("combat.weapons.ranged")
    end

    def self.thrown_weapon
      self.get("combat.weapons.thrown")
    end

    def self.use_boost?
      self.get("loot.boost")
    end

    self.init!
  end
end