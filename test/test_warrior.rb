require_relative "support/loader"

%w[
  action.rb
  actions.rb
  util/warrior.rb
  actions/warrior/warcry-yowlp.rb
  actions/warrior/bellow-all.rb
  actions/warrior/bellow-single.rb
  actions/warrior/growl.rb
  actions/warrior/fury.rb
  actions/warrior/disarm.rb
  actions/warrior/shield-trample.rb
  actions/warrior/riposte.rb
  actions/warrior/overpower.rb
  actions/warrior/reverse-strike.rb
  actions/combat/berserk.rb
].each {|f| load File.join(ROOT, f) }

module Shiva
  module Config
    @warrior_override = nil
    class << self
      attr_accessor :warrior_override
    end
    def self.warrior
      @warrior_override || {}
    end
  end
end

class TestWarrior < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    Shiva::Warrior.clear_reaction_ready!
    Shiva::Config.warrior_override = { enabled: true }
  end

  def teardown
    Shiva::Warrior.clear_reaction_ready!
    Shiva::Config.warrior_override = nil
  end

  def enable_pack(overrides = {})
    Shiva::Config.warrior_override = { enabled: true }.merge(overrides)
  end

  def foe(name, status: [], id: 1)
    FakeFoe.new(id: id, noun: "human", name: name, status: status)
  end

  def test_can_afford_uses_reserve_floor
    Char.stamina = 40
    assert Shiva::Warrior.can_afford?(:cripple)
    Char.stamina = 30
    refute Shiva::Warrior.can_afford?(:cripple)
  end

  def test_can_afford_respects_buffer
    Char.stamina = 65
    assert Shiva::Warrior.can_afford?(:bellow_all, buffer: 45)
    Char.stamina = 60
    refute Shiva::Warrior.can_afford?(:bellow_all, buffer: 45)
  end

  def test_can_afford_false_when_overexerted
    Char.stamina = 0
    refute Shiva::Warrior.can_afford?(:cripple)
  end

  def test_threat_ordering_skald_valravn_golem
    skald = foe("Grim Gigas Skald")
    valravn = foe("Eyeless Black Valravn")
    golem = foe("Behemothic Gorefrost Golem")
    assert Shiva::Warrior.score_foe(skald) > Shiva::Warrior.score_foe(valravn)
    assert Shiva::Warrior.score_foe(valravn) > Shiva::Warrior.score_foe(golem)
  end

  def test_upright_beats_prone
    golem = foe("Behemothic Gorefrost Golem")
    skald = foe("Grim Gigas Skald", status: ["prone"])
    assert Shiva::Warrior.score_foe(golem) > Shiva::Warrior.score_foe(skald)
  end

  def test_danger_levels
    skald = foe("Grim Gigas Skald")
    golem = foe("Behemothic Gorefrost Golem")
    assert_equal :high, Shiva::Warrior.danger([skald, golem])
    assert_equal :low, Shiva::Warrior.danger([golem])
  end

  def test_bellow_all_available_with_two_upright_foes
    foes = [foe("Grim Gigas Skald", id: 1), foe("Eyeless Black Valravn", id: 2)]
    env = FakeEnv.new(name: :main, foes: foes)
    Char.stamina = 90
    assert Shiva::WarriorBellowAll.new(env).available?(foes.first)
  end

  def test_growl_when_below_floor
    golem = foe("Behemothic Gorefrost Golem")
    env = FakeEnv.new(name: :main, foes: [golem])
    Char.stamina = 20
    assert Shiva::WarriorGrowl.new(env).available?(golem)
  end

  def test_berserk_allowed_in_group_only_with_pack_enabled
    $stunned = true
    Group.empty = false
    CMan.berserk = 6
    Char.stamina = 40
    env = FakeEnv.new(name: :main, foes: [foe("Human")])

    Shiva::Config.warrior_override = { enabled: false }
    refute Shiva::Berserk.new(env).available?

    Shiva::Config.warrior_override = { enabled: true }
    assert Shiva::Berserk.new(env).available?
  end

  def test_reactions_never_available_without_configured_pattern
    foe = foe("Human")
    env = FakeEnv.new(name: :main, foes: [foe])
    Shiva::Warrior.mark_reaction_ready!
    refute Shiva::WarriorRiposte.new(env).available?(foe)
    refute Shiva::WarriorOverpower.new(env).available?(foe)
    refute Shiva::WarriorReverseStrike.new(env).available?(foe)
  end

  def test_reactions_unavailable_when_flag_not_set
    foe = foe("Human")
    env = FakeEnv.new(name: :main, foes: [foe])
    enable_pack(reaction_prompt: /reaction ready/i)
    refute Shiva::WarriorRiposte.new(env).available?(foe)
  end

  def test_reactions_available_when_pattern_and_flag_set
    foe = foe("Human")
    env = FakeEnv.new(name: :main, foes: [foe])
    enable_pack(reaction_prompt: /reaction ready/i)
    Shiva::Warrior.mark_reaction_ready!
    assert Shiva::WarriorRiposte.new(env).available?(foe)
  end

  def test_pack_inert_when_disabled
    Shiva::Config.warrior_override = { enabled: false }
    golem = foe("Behemothic Gorefrost Golem")
    env = FakeEnv.new(name: :main, foes: [golem])
    Char.stamina = 100
    assert Shiva::Warrior.enabled? == false
    refute Shiva::WarriorBellowAll.new(env).available?(golem)
    refute Shiva::WarriorGrowl.new(env).available?(golem)
    refute Shiva::WarriorWarcryYowlp.new(env).available?(golem)
    refute Shiva::WarriorFury.new(env).available?(golem)
    refute Shiva::WarriorDisarm.new(env).available?(golem)
    refute Shiva::WarriorShieldTrample.new(env).available?(golem)
  end
end
