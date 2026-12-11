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
    assert actions.all? { |a| a.available?(foe) }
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

    assert refute Shiva::PaladinShieldTrample.new(env).available?(foe)
    assert refute Shiva::PaladinShieldThrow.new(env).available?(foe)
    assert refute Shiva::PaladinPulverize.new(env).available?(foe)
    assert refute Shiva::PaladinChastise.new(env).available?(foe)
    assert refute Shiva::PaladinPummel.new(env).available?(foe)
    assert refute Shiva::PaladinExcoriate.new(env).available?(foe)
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
end
