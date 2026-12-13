require_relative "support/loader"

class TestCManDisables < Minitest::Test
  include TestStubHelpers

  ACTIONS = {
    "staggering_blow" => [Shiva::StaggeringBlow, 22],
    "haymaker"        => [Shiva::Haymaker, 22],
    "dirtkick"        => [Shiva::Dirtkick, 24],
    "groin_kick"      => [Shiva::GroinKick, 26],
    "sucker_punch"    => [Shiva::SuckerPunch, 26],
  }.freeze

  def setup
    reset_lich_stubs
    $cman_available = true
    $cman_uses = []
    $cman_avail_calls = []
    $cman_marked = []
    CMan.define_singleton_method(:available?) { |name, target:| $cman_avail_calls << [name, target]; $cman_available }
    CMan.define_singleton_method(:use) { |name, id| $cman_uses << [name, id] }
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

  def build(long:)
    foe = FakeFoe.new(id: 7, status: [])
    env = FakeEnv.new(name: :main, foes: [foe])
    cls, _ = ACTIONS.fetch(long)
    [cls.new(env), foe]
  end

  ACTIONS.each do |long, (_, prio)|
    define_method("test_#{long}_available_and_uses") do
      action, foe = build(long: long)
      assert action.available?(foe)
      assert_equal [[long, "7"]], $cman_avail_calls
      assert_equal prio, action.priority
      action.apply(foe)
      assert_equal [[long, "7"]], $cman_uses
    end

    define_method("test_#{long}_unavailable_on_disabled") do
      action, foe = build(long: long)
      foe.status << "hurt"
      refute action.available?(foe)
    end

    define_method("test_#{long}_unavailable_when_marked_dead") do
      action, foe = build(long: long)
      $cman_marked << "7"
      refute action.available?(foe)
    end

    define_method("test_#{long}_unavailable_when_lich_says_no") do
      action, foe = build(long: long)
      $cman_available = false
      refute action.available?(foe)
    end
  end

  def test_unavailable_when_foe_nil
    action, _ = build(long: "staggering_blow")
    refute action.available?(nil)
  end
end
