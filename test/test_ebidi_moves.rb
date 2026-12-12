require_relative "support/loader"
require_relative "../util/gemstones"

class TestEbidiMoves < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    Shiva::Gemstones.reset!
  end

  def geospite_state
    Shiva::Gemstones.load!(["Gemstone 1: a jewel (equipped)", "    * Geomancer's Spite (Rank 1 of 5)"])
  end

  def foe(id: 1, status: [])
    FakeFoe.new(id: id, noun: "human", status: status)
  end

  # ShieldStrike
  def test_shield_strike_available
    Shield.strike = 3
    $checkstamina = 20
    action = Shiva::ShieldStrike.new(FakeEnv.new(foes: [foe]))
    assert action.available?(foe)
  end

  def test_shield_strike_unavailable_without_rank_or_stamina
    Shield.strike = 0
    action = Shiva::ShieldStrike.new(FakeEnv.new(foes: [foe]))
    refute action.available?(foe)

    Shield.strike = 3
    $checkstamina = 15
    refute action.available?(foe)
  end

  def test_shield_strike_unavailable_with_recent_use
    Shield.strike = 3
    $checkstamina = 20
    action = Shiva::ShieldStrike.new(FakeEnv.new(foes: [foe]))
    action.apply(foe)
    refute action.available?(foe)
    assert_equal [["shield strike #1"]], $fput_calls
  end

  # WarcryShout
  def test_warcry_shout_available
    $checkstamina = 30
    foes = [foe(id: 1), foe(id: 2)]
    action = Shiva::WarcryShout.new(FakeEnv.new(foes: foes))
    assert action.available?
  end

  def test_warcry_shout_unavailable_when_buffed
    $checkstamina = 30
    foes = [foe(id: 1), foe(id: 2)]
    Effects::Buffs.active = Set.new(["Shout"])
    refute Shiva::WarcryShout.new(FakeEnv.new(foes: foes)).available?
    Effects::Buffs.active = Set.new(["Warcry Shout"])
    refute Shiva::WarcryShout.new(FakeEnv.new(foes: foes)).available?
  end

  def test_warcry_shout_unavailable_with_low_stamina
    $checkstamina = 25
    refute Shiva::WarcryShout.new(FakeEnv.new(foes: [foe(id: 1), foe(id: 2)])).available?
  end

  def test_warcry_shout_applies_and_records_time
    $checkstamina = 30
    action = Shiva::WarcryShout.new(FakeEnv.new(foes: [foe(id: 1), foe(id: 2)]))
    action.apply
    assert_equal [["warcry shout"]], $fput_calls
    assert action.instance_variable_get(:@last_used) > Time.now - 5
  end

  def test_warcry_shout_available_after_25s_with_one_foe
    $checkstamina = 30
    action = Shiva::WarcryShout.new(FakeEnv.new(foes: [foe(id: 1)]))
    action.instance_variable_set(:@last_used, Time.now)
    refute action.available?
    action.instance_variable_set(:@last_used, Time.now - 30)
    assert action.available?
  end

  # Geospite
  def test_geospite_available_with_two_live_foes
    geospite_state
    action = Shiva::Geospite.new(FakeEnv.new(foes: [foe(id: 1), foe(id: 2)]))
    assert action.available?
  end

  def test_geospite_unavailable_with_dead_or_gone_foes
    geospite_state
    foes = [foe(id: 1, status: ["dead"]), foe(id: 2, status: ["gone"])]
    refute Shiva::Geospite.new(FakeEnv.new(foes: foes)).available?
  end

  def test_geospite_unavailable_after_recent_use
    geospite_state
    $dothistimeout_result = "Roundtime"
    $dothistimeout_return = "Roundtime"
    action = Shiva::Geospite.new(FakeEnv.new(foes: [foe(id: 1), foe(id: 2)]))
    action.apply
    refute action.available?
  end

  def test_geospite_apply_records_time_and_failure
    geospite_state
    $dothistimeout_result = "That property isn't ready yet."
    $dothistimeout_return = "That property isn't ready yet."
    action = Shiva::Geospite.new(FakeEnv.new(foes: [foe(id: 1), foe(id: 2)]))
    assert_equal :cooldown, action.apply
    refute Shiva::Gemstones.last_use("geospite")
  end

  def test_geospite_apply_success_records_only_use
    geospite_state
    $dothistimeout_result = "Roundtime"
    $dothistimeout_return = "Roundtime"
    action = Shiva::Geospite.new(FakeEnv.new(foes: [foe(id: 1), foe(id: 2)]))
    assert_equal :ok, action.apply
    refute action.available?
    refute Shiva::Gemstones.unusable?("geospite")
  end
end
