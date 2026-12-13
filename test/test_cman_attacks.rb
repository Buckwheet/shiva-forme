require_relative "support/loader"

class TestCManAttacks < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    $cman_available = true
    $cman_uses = []
    $cman_avail_calls = []
    $cman_marked = []
    $coup_ready = true
    CMan.define_singleton_method(:available?) { |name, target:| $cman_avail_calls << [name, target]; $cman_available }
    CMan.define_singleton_method(:use) { |*args| $cman_uses << args }
    CMan.define_singleton_method(:coup_ready?) { |_id| $coup_ready }
    @orig_marked_dead = Shiva.respond_to?(:marked_dead?) ? Shiva.method(:marked_dead?) : nil
    Shiva.define_singleton_method(:marked_dead?) { |id| $cman_marked.include?(id.to_s) }
  end

  def teardown
    if @orig_marked_dead
      Shiva.define_singleton_method(:marked_dead?, @orig_marked_dead)
    else
      Shiva.singleton_class.send(:remove_method, :marked_dead?)
    end
  end

  def build(klass, status: [], name: "Test Foe")
    foe = FakeFoe.new(id: 7, status: status, name: name)
    env = FakeEnv.new(name: :main, foes: [foe])
    [klass.new(env), foe, env]
  end

  def with_warrior_shim(sunderable: true)
    had_warrior = defined?(Shiva::Warrior)
    orig = nil
    if had_warrior
      orig = Shiva::Warrior.method(:sunderable?) if Shiva::Warrior.respond_to?(:sunderable?)
      Shiva::Warrior.define_singleton_method(:sunderable?) { |_foe| sunderable }
    else
      shim = Module.new
      shim.define_singleton_method(:sunderable?) { |_foe| sunderable }
      Shiva.send(:const_set, :Warrior, shim)
    end
    yield
  ensure
    if had_warrior
      if orig
        Shiva::Warrior.define_singleton_method(:sunderable?, orig)
      else
        Shiva::Warrior.singleton_class.send(:remove_method, :sunderable?) if Shiva::Warrior.respond_to?(:sunderable?)
      end
    else
      Shiva.send(:remove_const, :Warrior)
    end
  end

  def test_sunder_shield_available_and_uses
    with_warrior_shim(sunderable: true) do
      action, foe, _ = build(Shiva::SunderShield)
      assert action.available?(foe)
      assert_equal [["sunder_shield", "#7"]], $cman_avail_calls
      assert_equal 20, action.priority
      action.apply(foe)
      assert_equal [["sunder_shield", "#7"]], $cman_uses
    end
  end

  def test_sunder_shield_unavailable_when_not_sunderable
    with_warrior_shim(sunderable: false) do
      action, foe, _ = build(Shiva::SunderShield)
      refute action.available?(foe)
    end
  end

  def test_sunder_shield_unavailable_when_warrior_missing
    action, foe, _ = build(Shiva::SunderShield)
    refute action.available?(foe)
  end

  def test_leap_attack_requires_flying
    action, foe, _ = build(Shiva::LeapAttack, status: ["flying"])
    assert action.available?(foe)
    action2, foe2, _ = build(Shiva::LeapAttack, status: [])
    refute action2.available?(foe2)
  end

  def test_leap_attack_uses_flying_method_when_defined
    foe = FakeFoe.new(id: 7, status: [])
    def foe.flying?; true; end
    env = FakeEnv.new(name: :main, foes: [foe])
    action = Shiva::LeapAttack.new(env)
    assert action.available?(foe)
  end

  def test_leap_attack_apply_uses_cman_and_awaits
    $timer_await = []
    orig = Timer.method(:await)
    Timer.define_singleton_method(:await) { |*_| $timer_await << true }
    begin
      action, foe, _ = build(Shiva::LeapAttack, status: ["flying"])
      action.apply(foe)
      assert_equal [["leap_attack", "#7"]], $cman_uses
      assert_equal 1, $timer_await.size
    ensure
      Timer.define_singleton_method(:await, orig)
    end
  end

  def test_leap_attack_unavailable_when_lich_says_no
    action, foe, _ = build(Shiva::LeapAttack, status: ["flying"])
    $cman_available = false
    refute action.available?(foe)
  end

  def test_coup_de_grace_requires_coup_ready
    action, foe, _ = build(Shiva::CoupDeGrace)
    assert action.available?(foe)
    $coup_ready = false
    refute action.available?(foe)
  end

  def test_coup_de_grace_apply_uses_cman_and_awaits
    $timer_await = []
    orig = Timer.method(:await)
    Timer.define_singleton_method(:await) { |*_| $timer_await << true }
    begin
      action, foe, _ = build(Shiva::CoupDeGrace)
      action.apply(foe)
      assert_equal [["coup_de_grace", "#7"]], $cman_uses
      assert_equal 1, $timer_await.size
    ensure
      Timer.define_singleton_method(:await, orig)
    end
  end

  def test_coup_de_grace_availability_respects_defined_guard
    src = File.read(File.join(__dir__, "..", "actions", "combat", "coup-de-grace.rb"))
    assert_match(/defined\?\(CMan\)/, src)
    action, foe, _ = build(Shiva::CoupDeGrace)
    $coup_ready = false
    refute action.available?(foe)
  end

  def test_true_strike_available_and_uses
    action, foe, _ = build(Shiva::TrueStrike)
    assert action.available?(foe)
    assert_equal 45, action.priority
    action.apply(foe)
    assert_equal [["true_strike", "#7"]], $cman_uses
  end

  def test_spin_attack_available_and_uses
    action, foe, _ = build(Shiva::SpinAttack)
    assert action.available?(foe)
    assert_equal 45, action.priority
    action.apply(foe)
    assert_equal [["spin_attack", "#7"]], $cman_uses
  end

  def test_surge_of_strength_no_target_and_buff_gate
    foe = FakeFoe.new(id: 7, status: [])
    env = FakeEnv.new(name: :main, foes: [foe])
    action = Shiva::SurgeOfStrength.new(env)
    assert action.available?
    assert_equal 8, action.priority
    action.apply
    assert_equal [["surge_of_strength"]], $cman_uses
    Effects::Buffs.active = Set.new(["Surge of Strength"])
    refute action.available?
  end

  def test_surge_of_strength_unavailable_when_no_foes
    env = FakeEnv.new(name: :main, foes: [])
    action = Shiva::SurgeOfStrength.new(env)
    refute action.available?
  end

  def test_marked_dead_blocks_target_actions
    action, foe, _ = build(Shiva::TrueStrike)
    $cman_marked << "7"
    refute action.available?(foe)
  end

  def test_unavailable_when_lich_says_no
    action, foe, _ = build(Shiva::TrueStrike)
    $cman_available = false
    refute action.available?(foe)
  end

  def test_unavailable_when_foe_nil
    action, _, _ = build(Shiva::TrueStrike)
    refute action.available?(nil)
  end
end
