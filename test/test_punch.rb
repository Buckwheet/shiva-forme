require_relative "support/loader"

class TestPunch < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
  end

  def build(uac: true, foe_id: 7)
    foe = FakeFoe.new(id: foe_id, noun: "valravn", status: [])
    Tactic.set(:uac?, uac)
    [Shiva::Punch.new(FakeEnv.new(name: :main, foes: [foe])), foe]
  end

  def test_available_when_foe_present_and_uac
    action, foe = build
    assert action.available?(foe)
  end

  def test_unavailable_without_uac
    action, foe = build(uac: false)
    refute action.available?(foe)
  end

  def test_unavailable_without_foe
    action = Shiva::Punch.new(FakeEnv.new(name: :main, foes: []))
    Tactic.set(:uac?, true)
    refute action.available?(nil)
  end

  def test_apply_puts_punch_command
    action, foe = build
    action.apply(foe)
    assert_equal [["punch #7"]], $fput_calls
  end

  def test_priority_is_filler
    action, _foe = build
    assert_equal 90, action.priority
  end
end
