require_relative "support/loader"

module Shiva
  module Config
    def self.paladin
      $test_paladin_config
    end
  end
end

%w[
  actions/paladin/shared.rb
  actions/paladin/rejuvenation.rb
  actions/paladin/shield-trample.rb
  actions/paladin/shield-throw.rb
  actions/paladin/ethereal-string.rb
  actions/paladin/pulverize.rb
  actions/paladin/chastise.rb
  actions/paladin/pummel.rb
  actions/paladin/excoriate.rb
  actions/paladin/hurl.rb
].each {|f| load File.join(ROOT, f) }

$dothistimeout_calls = 0
$dothistimeout_return = nil
def dothistimeout(*_args)
  $dothistimeout_calls += 1
  $dothistimeout_return
end

class TestPaladin < Minitest::Test
  include TestStubHelpers

  FULL_CONFIG = {
    enabled: true,
    weapon_noun: "hammer",
    mode: "hybrid",
    attack_stance: "offensive",
    defend_stance: "defensive",
    max_cycle: 5,
    min_stam: 60,
    maneuver_stam: 75,
    min_mana: 50,
    rejuv_stam: 100,
    trample: true,
    excoriate: true,
    reset_mode: "raise"
  }

  def setup
    reset_lich_stubs
    $paladin_hammer_state = nil
    $test_paladin_config = FULL_CONFIG.dup
    $dothistimeout_calls = 0
    $dothistimeout_return = nil
    Spell[1607].known = true
  end

  def state
    Shiva::Paladin.state
  end

  def foe_pair
    [FakeFoe.new(id: 1, noun: "human", status: []),
     FakeFoe.new(id: 2, noun: "human", status: [])]
  end

  def all_actions(env)
    [
      Shiva::PaladinRejuvenation.new(env),
      Shiva::PaladinShieldTrample.new(env),
      Shiva::PaladinShieldThrow.new(env),
      Shiva::PaladinEtherealString.new(env),
      Shiva::PaladinPulverize.new(env),
      Shiva::PaladinChastise.new(env),
      Shiva::PaladinPummel.new(env),
      Shiva::PaladinExcoriate.new(env),
      Shiva::PaladinHurl.new(env)
    ]
  end

  def test_priority_order_with_everything_available
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    $checkstamina = 100
    Char.mana = 100
    actions = all_actions(env)
    assert(actions.all? { |a| a.available?(foe) })
    assert actions.map(&:priority) == [10, 20, 30, 40, 50, 60, 70, 80, 90]
  end

  def test_shield_throw_requires_two_targets
    foe = FakeFoe.new(id: 1, noun: "human", status: [])
    env = FakeEnv.new(name: :main, foes: [foe])
    action = Shiva::PaladinShieldThrow.new(env)
    refute action.available?(foe)

    _, other = foe_pair
    env2 = FakeEnv.new(name: :main, foes: [foe, other])
    assert Shiva::PaladinShieldThrow.new(env2).available?(foe)
  end

  def test_pulverize_blocked_after_two_swings_into_cycle
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    action = Shiva::PaladinPulverize.new(env)

    state[:active] = true
    state[:swings] = 3
    refute action.available?(foe)

    state[:swings] = 2
    assert action.available?(foe)
  end

  def test_overexerted_blocks_stamina_moves_hurl_still_available
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    state[:overexerted_until] = Time.now + 600

    refute Shiva::PaladinShieldTrample.new(env).available?(foe)
    refute Shiva::PaladinShieldThrow.new(env).available?(foe)
    refute Shiva::PaladinPulverize.new(env).available?(foe)
    refute Shiva::PaladinChastise.new(env).available?(foe)
    refute Shiva::PaladinPummel.new(env).available?(foe)
    refute Shiva::PaladinExcoriate.new(env).available?(foe)
    assert Shiva::PaladinHurl.new(env).available?(foe)
  end

  def test_activate_string_stops_after_two_failed_raises
    $dothistimeout_return = nil
    Shiva::Paladin.activate_string
    assert_equal 2, $dothistimeout_calls
    refute state[:active]

    $dothistimeout_calls = 0
    $dothistimeout_return = "tugging on your very existence ceases"
    Shiva::Paladin.activate_string
    assert_equal 2, $dothistimeout_calls
    refute state[:active]
  end

  def test_pack_inert_when_not_enabled
    $test_paladin_config = FULL_CONFIG.merge(enabled: false)
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    all_actions(env).each do |action|
      refute action.available?(foe)
    end
  end

  def test_pummel_guard_active_with_three_swings_unavailable
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    action = Shiva::PaladinPummel.new(env)
    state[:active] = true
    state[:swings] = 3
    refute action.available?(foe)
  end

  def test_pummel_guard_inactive_available
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    action = Shiva::PaladinPummel.new(env)
    state[:active] = false
    state[:swings] = 3
    assert action.available?(foe)
  end

  def test_overexertion_line_sets_lockout_and_blocks_stamina_moves
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    $get_lines = ["You hear a loud *POP* come from your muscles!"]
    Shiva::PaladinHurl.new(env).apply(foe)
    assert state[:overexerted_until] > Time.now + 100
    refute Shiva::PaladinShieldThrow.new(env).available?(foe)
    refute Shiva::PaladinPummel.new(env).available?(foe)
  end

  def test_other_player_pop_does_not_set_lockout
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    $get_lines = ["You hear a loud *POP* come from Karkith's muscles!", "Roundtime: 1"]
    Shiva::PaladinHurl.new(env).apply(foe)
    assert state[:overexerted_until] <= Time.now
  end

  def test_string_off_line_deactivates_and_zeroes_swings
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    state[:active] = true
    state[:swings] = 3
    $get_lines = ["Lacking the essence to feed your exotic hammer's power, the tugging sensation in your limbs begins to fade.  The surge of power slowly dissipates.", "Roundtime: 1"]
    Shiva::PaladinHurl.new(env).apply(foe)
    refute state[:active]
    assert_equal 0, state[:swings]
  end

  def test_count_own_swings_counts_single_and_aoe_ignores_others
    lines = [
      "With a quick flick of your wrist, you deftly send an exotic hammer into flight.",
      "  AS: +875 vs DS: +794 with AvD: +32 + d100 roll: +52 = +165",
      "With deliberate brutality, you bring your hammer around to pummel an eyeless black valravn!",
      "  CS: +429 - TD: +380 ..."
    ]
    assert_equal 2, Shiva::Paladin.count_own_swings(lines)

    other_lines = ["Karkith swings his hammer!", "  AS: +875 ..."]
    assert_equal 0, Shiva::Paladin.count_own_swings(other_lines)

    aoe_lines = [
      "You wheel your hammer around to pulverize your enemies!",
      "  AS: +100 ...",
      "  AS: +200 ..."
    ]
    assert_equal 2, Shiva::Paladin.count_own_swings(aoe_lines)
  end

  def test_cooldown_not_set_without_roundtime
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    $get_lines = ["What were you referring to?"]
    Shiva::PaladinPulverize.new(env).apply(foe)
    assert state[:last_pulverize] <= Time.now - 10
  end

  def test_cooldown_set_when_roundtime_seen
    foe, other = foe_pair
    env = FakeEnv.new(name: :main, foes: [foe, other])
    state[:active] = true
    $get_lines = ["You wheel your hammer around to pulverize your enemies!", "  AS: +100 ...", "Roundtime: 3.5"]
    Shiva::PaladinPulverize.new(env).apply(foe)
    assert state[:last_pulverize] > Time.now - 10
    assert_equal 1, state[:swings]
  end

  def test_seven_actions_send_command_with_hash_target
    actions = [
      Shiva::PaladinShieldTrample,
      Shiva::PaladinShieldThrow,
      Shiva::PaladinPulverize,
      Shiva::PaladinChastise,
      Shiva::PaladinPummel,
      Shiva::PaladinExcoriate,
      Shiva::PaladinHurl
    ]
    actions.each do |klass|
      $put_calls = []
      foe, other = foe_pair
      env = FakeEnv.new(name: :main, foes: [foe, other])
      klass.new(env).apply(foe)
      cmds = $put_calls.map { |c| c.first }
      assert cmds.any? { |c| c.end_with?('#1') }, "#{klass} did not send command ending in #1: #{cmds.inspect}"
    end
  end

  def test_resolve_live_target_dead_foe_returns_fallback_hash_id
    dead = FakeFoe.new(id: 1, noun: 'human', status: ['dead'])
    live = FakeFoe.new(id: 2, noun: 'human', status: [])
    fallback, cmd = Shiva::Paladin.resolve_live_target(dead, 'hurl #1', [dead, live])
    assert_equal live, fallback
    assert_equal 'hurl #2', cmd
  end
end
