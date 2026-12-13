require_relative "support/loader"
require_relative "../util/creature_traits"
load File.join(ROOT, "util/warrior.rb") unless defined?(Shiva::Warrior)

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

class TestCreatureTraits < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    Shiva::CreatureTraits.reset!
    Shiva::Config.warrior_override = { enabled: true, enable_disarm: true }
  end

  def teardown
    Shiva::CreatureTraits.reset!
    Shiva::Config.warrior_override = nil
  end

  def test_block_line_marks_shield
    Shiva::CreatureTraits.record("With no room to spare, a brawny gigas shield-maiden blocks Ebidi with her golden targe!")
    assert Shiva::CreatureTraits.shield?("brawny gigas shield-maiden")
    refute Shiva::CreatureTraits.weapon?("brawny gigas shield-maiden")
  end

  def test_parry_line_marks_weapon
    Shiva::CreatureTraits.record("A brawny gigas shield-maiden parries the attack with her golden targe!")
    assert Shiva::CreatureTraits.weapon?("brawny gigas shield-maiden")
  end

  def test_swing_line_marks_weapon
    Shiva::CreatureTraits.record("A brawny gigas shield-maiden swings a golden targe at Ebidi!")
    assert Shiva::CreatureTraits.weapon?("brawny gigas shield-maiden")
  end

  def test_unknown_creature_is_false
    refute Shiva::CreatureTraits.shield?("some unknown creature")
    refute Shiva::CreatureTraits.weapon?("some unknown creature")
  end

  def test_disarmable_uses_weapon_trait
    Shiva::CreatureTraits.record("A brawny gigas shield-maiden swings a golden targe at Ebidi!")
    foe = FakeFoe.new(id: 1, noun: "human", name: "brawny gigas shield-maiden", status: [])
    assert Shiva::Warrior.disarmable?(foe)
  end

  def test_sunderable_uses_shield_trait
    Shiva::CreatureTraits.record("With no room to spare, a brawny gigas shield-maiden blocks Ebidi with her golden targe!")
    foe = FakeFoe.new(id: 1, noun: "human", name: "brawny gigas shield-maiden", status: [])
    assert Shiva::Warrior.sunderable?(foe)
  end
end
