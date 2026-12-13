require_relative "support/loader"

ROOT = File.expand_path("..", __dir__)
load File.join(ROOT, "util/creature.rb")

class TestSetupFlying < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    Creature.instance_variable_set(:@flying_ids, {})
  end

  def teardown
    Creature.instance_variable_set(:@flying_ids, {})
  end

  def build_tackle(status: [])
    foe = FakeFoe.new(id: 1, noun: "human", status: status, tall: true)
    env = FakeEnv.new(name: :main, foes: [foe], seen: [])
    CMan.feint = 4
    $checkstamina = 25
    [Shiva::Tackle.new(env), foe]
  end

  def test_tackle_apply_sends_cman_tackle
    action, foe = build_tackle
    action.apply(foe)
    assert_includes $fput_calls, ["cman tackle #1"]
  end

  def test_tackle_unavailable_for_flying_foe_status
    action, foe = build_tackle(status: [:flying])
    refute action.available?(foe)
  end

  def test_tackle_unavailable_for_marked_flying_foe
    Creature.mark_flying(1)
    action, foe = build_tackle
    refute action.available?(foe)
  end

  def test_mark_flying_then_flying_id_true
    Creature.mark_flying(7)
    assert Creature.flying_id?(7)
  end

  def test_flying_id_false_after_121_seconds
    Creature.mark_flying(8)
    real_now = Time.method(:now)
    Time.define_singleton_method(:now) { real_now.call + 121 }
    refute Creature.flying_id?(8)
  ensure
    Time.singleton_class.send(:define_method, :now, real_now)
  end
end
