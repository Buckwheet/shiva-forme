# frozen_string_literal: true

require_relative 'support/loader'

load File.expand_path('../actions/combat/tangle-weed.rb', __dir__)

class TestTangleWeed < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    @cast_calls = []
    cast_calls = @cast_calls
    Spell[610].known = true
    Spell[610].define_singleton_method(:affordable?) { true }
    Spell[610].define_singleton_method(:cast) { |target| cast_calls << target }
  end

  def env(foes:)
    FakeEnv.new(name: :main, foes: foes)
  end

  def foe(id: 1, status: ['prone'])
    FakeFoe.new(id: id, status: status)
  end

  def test_available_for_prone_foe_when_known_and_affordable
    action = Shiva::TangleWeed.new(env(foes: [foe]))
    assert action.available?(foe)
  end

  def test_unavailable_when_foe_not_down
    f = foe(status: [])
    action = Shiva::TangleWeed.new(env(foes: [f]))
    refute action.available?(f)
  end

  def test_unavailable_when_spell_not_known
    Spell[610].known = false
    f = foe
    action = Shiva::TangleWeed.new(env(foes: [f]))
    refute action.available?(f)
  end

  def test_unavailable_when_spell_not_affordable
    Spell[610].define_singleton_method(:affordable?) { false }
    f = foe
    action = Shiva::TangleWeed.new(env(foes: [f]))
    refute action.available?(f)
  end

  def test_unavailable_when_nil_foe
    action = Shiva::TangleWeed.new(env(foes: []))
    refute action.available?(nil)
  end

  def test_apply_casts_and_remembers_once_per_target
    f = foe(id: 7)
    action = Shiva::TangleWeed.new(env(foes: [f]))
    action.apply(f)
    assert_equal ['#7'], @cast_calls
    refute action.available?(f)

    other = foe(id: 8, status: ['knocked down'])
    assert action.available?(other)
  end

  def test_priority_is_low
    assert_equal 15, Shiva::TangleWeed.new(env(foes: [])).priority
  end
end
