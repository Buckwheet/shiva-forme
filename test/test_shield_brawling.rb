require_relative "support/loader"
load File.join(ROOT, "util/warrior.rb") unless defined?(Shiva::Warrior)

class TestShieldBrawling < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    $danger_level = :high
    $shield_available = true
    $shield_uses = []
    $shield_avail_calls = []
    $weapon_available = true
    $weapon_uses = []
    $weapon_avail_calls = []
    $marked_dead = []

    Shield.define_singleton_method(:available?) { |name, target: nil| $shield_avail_calls << [name, target]; $shield_available }
    Shield.define_singleton_method(:use) { |name, *args| $shield_uses << [name, *args] }
    Weapon.define_singleton_method(:available?) { |name, target: nil| $weapon_avail_calls << [name, target]; $weapon_available }
    Weapon.define_singleton_method(:use) { |name, *args| $weapon_uses << [name, *args] }

    @orig_marked_dead = Shiva.respond_to?(:marked_dead?) ? Shiva.method(:marked_dead?) : nil
    Shiva.define_singleton_method(:marked_dead?) { |id| $marked_dead.include?(id.to_s) }

    @orig_danger = Shiva::Warrior.respond_to?(:danger) ? Shiva::Warrior.method(:danger) : nil
    Shiva::Warrior.define_singleton_method(:danger) { |_foes| $danger_level }
  end

  def teardown
    if @orig_marked_dead
      Shiva.define_singleton_method(:marked_dead?, @orig_marked_dead)
    else
      Shiva.singleton_class.send(:remove_method, :marked_dead?)
    end
    if @orig_danger
      Shiva::Warrior.define_singleton_method(:danger, @orig_danger)
    else
      Shiva::Warrior.singleton_class.send(:remove_method, :danger)
    end
  end

  def build(klass, id: 7)
    foe = FakeFoe.new(id: id, status: [])
    env = FakeEnv.new(name: :main, foes: [foe])
    [klass.new(env), foe, env]
  end

  def test_shield_charge_available_and_uses
    action, foe, _ = build(Shiva::ShieldCharge)
    assert action.available?(foe)
    assert_equal [["shield_charge", "7"]], $shield_avail_calls
    assert_equal 28, action.priority
    action.apply(foe)
    assert_equal [["shield_charge", "7"]], $shield_uses
  end

  def test_shield_charge_unavailable_when_disabled
    action, foe, _ = build(Shiva::ShieldCharge)
    $shield_available = false
    refute action.available?(foe)
  end

  def test_shield_charge_unavailable_when_marked_dead
    action, foe, _ = build(Shiva::ShieldCharge)
    $marked_dead << "7"
    refute action.available?(foe)
  end

  def test_shield_pin_available_and_uses
    action, foe, _ = build(Shiva::ShieldPin)
    assert action.available?(foe)
    assert_equal [["shield_pin", "7"]], $shield_avail_calls
    assert_equal 30, action.priority
    action.apply(foe)
    assert_equal [["shield_pin", "7"]], $shield_uses
  end

  def test_shield_pin_unavailable_when_disabled
    action, foe, _ = build(Shiva::ShieldPin)
    $shield_available = false
    refute action.available?(foe)
  end

  def test_steely_resolve_available_when_high_danger_and_buff_absent
    action, foe, _ = build(Shiva::SteelyResolve)
    assert action.available?(foe)
    action.apply(foe)
    assert_equal [["steely_resolve"]], $shield_uses
    assert_equal 9, action.priority
  end

  def test_steely_resolve_unavailable_when_danger_not_high
    $danger_level = :medium
    action, foe, _ = build(Shiva::SteelyResolve)
    refute action.available?(foe)
  end

  def test_steely_resolve_unavailable_when_buff_active
    Effects::Buffs.active = Set.new(["Tower Shield"])
    action, foe, _ = build(Shiva::SteelyResolve)
    refute action.available?(foe)
  end

  def test_twin_hammerfists_available_and_uses
    action, foe, _ = build(Shiva::TwinHammerfists)
    assert action.available?(foe)
    assert_equal [["twin_hammerfists", "7"]], $weapon_avail_calls
    assert_equal 24, action.priority
    action.apply(foe)
    assert_equal [["twin_hammerfists", "7"]], $weapon_uses
  end

  def test_twin_hammerfists_unavailable_when_disabled_foe
    action, foe, _ = build(Shiva::TwinHammerfists)
    foe.status << "stunned"
    refute action.available?(foe)
  end

  def test_twin_hammerfists_unavailable_when_weapon_unavailable
    action, foe, _ = build(Shiva::TwinHammerfists)
    $weapon_available = false
    refute action.available?(foe)
  end
end
