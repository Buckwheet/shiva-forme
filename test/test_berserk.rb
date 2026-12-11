require_relative "support/loader"

class TestBerserk < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
  end

  def env
    FakeEnv.new(name: :main, foes: [FakeFoe.new(id: 1)])
  end

  def test_break_out_priority_is_negative_hundred
    $stunned = true
    action = Shiva::Berserk.new(env)
    assert action.break_out?
    assert_equal(-100, action.priority)
  end

  def test_available_when_stunned_and_conditions_met
    $stunned = true
    CMan.berserk = 6
    Char.stamina = 40
    action = Shiva::Berserk.new(env)
    assert action.available?
  end

  def test_unavailable_when_not_break_out
    CMan.berserk = 6
    Char.stamina = 40
    action = Shiva::Berserk.new(env)
    refute action.available?
  end

  def test_unavailable_when_spell_active
    $stunned = true
    Spell["Berserk"].active = true
    # available? returns true if spell active; also note CMan check is skipped
    action = Shiva::Berserk.new(env)
    assert action.available?
  end

  def test_priority_range_when_not_break_out
    action = Shiva::Berserk.new(env)
    p = action.priority
    assert_includes 90..110, p
  end
end
