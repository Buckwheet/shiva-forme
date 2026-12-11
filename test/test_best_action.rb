require_relative "support/loader"

class TestBestAction < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    Shiva::Cripple::Seen.clear
  end

  def test_best_action_returns_lowest_priority_available
    foe = FakeFoe.new(id: 1, noun: "human", status: [], tall: true)
    env = FakeEnv.new(name: :main, foes: [foe])
    CMan.feint = 4
    $checkstamina = 25
    action = Shiva::Tackle.new(env)
    best = Shiva::Actions.best_action([action], foe)
    assert_equal action, best
  end

  def test_best_action_returns_noop_when_none_available
    foe = FakeFoe.new(id: 1, noun: "human", status: [], tall: true)
    env = FakeEnv.new(name: :main, foes: [foe])
    CMan.feint = 0
    $checkstamina = 0
    action = Shiva::Tackle.new(env)
    best = Shiva::Actions.best_action([action], foe)
    assert_equal :noop, best
  end
end
