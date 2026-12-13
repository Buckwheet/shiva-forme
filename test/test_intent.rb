require_relative "support/loader"

# ---- step-mode stubs (game globals not present in the sh-4 stubs) ----
module Log
  def self.out(*_args); end
end

def dead?; false; end

class CreatureStub
  def initialize(obj); @obj = obj; end
  def method_missing(name, *args)
    @obj.respond_to?(name) ? @obj.send(name, *args) : super
  end
  def respond_to_missing?(_name, _inc = false); true; end
end
Creature = CreatureStub

module GameObj
  @targets = []
  class << self
    attr_accessor :targets
  end
end

class RoomStub
  attr_accessor :id
  def initialize(id); @id = id; end
end

module Room
  @current = nil
  class << self
    attr_accessor :current
  end
end

class GroupStub
  def leader?; false; end
end

# ---- load the step-relevant files ----
%w[
  environment.rb
  stages/main.rb
  environments/buckhunter.rb
].each {|f| load File.join(ROOT, f) }

# ---- load shiva.rb (skip its config require and bottom-of-file imports) ----
require "tmpdir"
require "fileutils"
tmp_home = Dir.mktmpdir
FileUtils.mkdir_p(File.join(tmp_home, "gemstone", "shiva"))
File.write(File.join(tmp_home, "gemstone", "shiva", "action.rb"), "")
File.write(File.join(tmp_home, "gemstone", "shiva", "actions.rb"), "")
orig_home = ENV["HOME"]
ENV["HOME"] = tmp_home
$LOADED_FEATURES << File.expand_path("../config.rb", __dir__)
module Shiva
  module Config
    def self.init!; end
  end
end
require_relative "../shiva"
ENV["HOME"] = orig_home

# ---- test actions ----
class IntentDisablerProbe < Shiva::Action
  def self.role; :disabler; end
  def priority; 0; end
  def available?(_foe); true; end
  def apply(_foe); nil; end
end

class IntentDamageProbe < Shiva::Action
  def priority; 0; end
  def available?(_foe); true; end
  def apply(_foe); nil; end
end

class TestIntent < Minitest::Test
  include TestStubHelpers

  def setup
    @orig_known = Shiva::Actions::Known.dup
    reset_lich_stubs
    $buckhunter_intent = nil
    GameObj.targets = [
      FakeFoe.new(id: 1, noun: "human", status: [], tall: true),
      FakeFoe.new(id: 2, noun: "human", status: [], tall: true)
    ]
    stub_room
    Group.empty = true
    Shiva::Actions::Known.clear
    Shiva::Environment.find(:buckhunter).reset!
  end

  def stub_room
    # test_step_log redefines Room.current; restore our stub for these tests
    @orig_room_current = Room.singleton_class.instance_method(:current)
    Room.define_singleton_method(:current) { @current }
    Room.current = RoomStub.new(1)
  end

  def teardown
    Shiva::Actions::Known.replace(@orig_known) if @orig_known
    return unless @orig_room_current

    Room.singleton_class.send(:define_method, :current, @orig_room_current)
  end

  def register(*classes)
    classes.each {|c| Shiva::Actions.register(c) }
    Shiva::Environment.find(:buckhunter).reset!
  end

  def intent(overrides = {})
    $buckhunter_intent = {
      priority: "2",
      disabled: ["2"],
      room: 1,
      ts: Time.now
    }.merge(overrides)
  end

  def best
    env = Shiva::Environment.find(:buckhunter)
    env.step_mode = true
    env.best_action
  end

  def test_fresh_intent_steers_disabler_to_priority_id
    register(IntentDisablerProbe)
    intent
    _action, foe = best
    assert_equal 2, foe.id
  end

  def test_fresh_intent_steers_damage_to_disabled_id
    register(IntentDamageProbe)
    intent
    _action, foe = best
    assert_equal 2, foe.id
  end

  def test_stale_intent_is_ignored
    register(IntentDisablerProbe)
    intent(ts: Time.now - 11)
    _action, foe = best
    assert_equal 1, foe.id
  end

  def test_other_room_intent_is_ignored
    register(IntentDamageProbe)
    intent(room: 999)
    _action, foe = best
    assert_equal 1, foe.id
  end

  def test_nil_global_is_ignored
    register(IntentDamageProbe)
    _action, foe = best
    assert_equal 1, foe.id
  end

  def test_intent_helpers_are_safe
    assert_equal false, Shiva::Intent.fresh?
    assert_nil Shiva::Intent.priority_id
    assert_equal [], Shiva::Intent.disabled_ids

    $buckhunter_intent = "garbage"
    assert_equal false, Shiva::Intent.fresh?
    assert_nil Shiva::Intent.priority_id
    assert_equal [], Shiva::Intent.disabled_ids

    $buckhunter_intent = { priority: "3", disabled: "nope", room: 1, ts: Time.now }
    assert_equal "3", Shiva::Intent.priority_id
    assert_equal [], Shiva::Intent.disabled_ids
  end
end
