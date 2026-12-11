require_relative "support/loader"

class TestShieldThrow < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
  end

  def build(cooldown: false)
    foe = FakeFoe.new(id: 1, noun: "human", status: [])
    other = FakeFoe.new(id: 2, noun: "human", status: [])
    env = FakeEnv.new(name: :main, foes: [foe, other])
    $checkrt = 0
    $checkstamina = 90
    Tactic.set(:shield?, true)
    Char.prof = "Warrior"
    Effects::Cooldowns.active = Set.new(["Shield Throw"]) if cooldown
    [Shiva::ShieldThrow.new(env), foe]
  end

  def test_available_when_conditions_met
    action, foe = build
    assert action.available?(foe)
  end

  def test_unavailable_when_cooldown
    action, foe = build(cooldown: true)
    refute action.available?(foe)
  end
end

class TestFeint < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
  end

  def build(seen_ids: [])
    foe = FakeFoe.new(id: 1, noun: "human", status: [])
    env = FakeEnv.new(name: :main, foes: [foe], seen: seen_ids.dup)
    CMan.feint = 4
    $checkstamina = 30
    [Shiva::Feint.new(env), foe]
  end

  def test_available_when_conditions_met
    action, foe = build
    assert action.available?(foe)
  end

  def test_unavailable_when_seen
    action, foe = build(seen_ids: [foe_id])
    refute action.available?(foe)
  end

  def foe_id; 1; end
end

class TestTackle < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
  end

  def build(tall: true)
    foe = FakeFoe.new(id: 1, noun: "human", status: [], tall: tall)
    env = FakeEnv.new(name: :main, foes: [foe], seen: [])
    CMan.feint = 4
    $checkstamina = 25
    [Shiva::Tackle.new(env), foe]
  end

  def test_available_when_conditions_met
    action, foe = build
    assert action.available?(foe)
  end

  def test_unavailable_when_short
    action, foe = build(tall: false)
    refute action.available?(foe)
  end
end
