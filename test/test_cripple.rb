require_relative "support/loader"

class TestCripple < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    Shiva::Cripple::Seen.clear
  end

  def build(noun: "human", status: [], stamina: 25, edged: true, cripple_rank: 4)
    foe = FakeFoe.new(id: 1, noun: noun, status: status)
    env = FakeEnv.new(name: :main, foes: [foe])
    Weapon.cripple = cripple_rank
    Tactic.set(:edged?, edged)
    $checkstamina = stamina
    [Shiva::Cripple.new(env), foe]
  end

  def test_available_when_conditions_met
    action, foe = build
    assert action.available?(foe)
  end

  def test_unavailable_on_immune_noun
    action, foe = build(noun: "crawler")
    refute action.available?(foe)
  end

  def test_unavailable_on_nonempty_status
    action, foe = build(status: ["hurt"])
    refute action.available?(foe)
  end

  def test_unavailable_when_stamina_low
    action, foe = build(stamina: 10)
    refute action.available?(foe)
  end

  def test_priority_range
    action, _ = build
    assert_includes 40..60, action.priority
  end
end
