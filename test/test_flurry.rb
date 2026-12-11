require_relative "support/loader"

class TestFlurry < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
  end

  def build(prof: "Mage", buff: false, foe_count: 2)
    foes = foe_count.times.map {|i| FakeFoe.new(id: i + 1, noun: "human", status: []) }
    env = FakeEnv.new(name: :main, foes: foes)
    Tactic.set(:edged?, true)
    $checkstamina = 100
    Effects::Buffs.active = Set.new(["Slashing Strikes"]) if buff
    Char.prof = prof
    [Shiva::Flurry.new(env), foes.first]
  end

  def test_available_when_conditions_met
    action, foe = build
    assert action.available?(foe)
  end

  def test_unavailable_while_slashing_strikes_buff
    action, foe = build(prof: "Mage", buff: true)
    refute action.available?(foe)
  end

  def test_unavailable_with_four_foes
    action, foe = build(foe_count: 4)
    refute action.available?(foe)
  end

  def test_available_with_slashing_strikes_buff_when_warrior
    action, foe = build(prof: "Warrior", buff: true)
    assert action.available?(foe)
  end
end
