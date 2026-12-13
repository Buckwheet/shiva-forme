require_relative "support/loader"

# ---- step-mode stubs ----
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

class GroupStub
  def leader?; false; end
end

# ---- load shiva.rb ----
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

# ---- load the step-relevant files ----
%w[
  environment.rb
  stages/main.rb
  environments/buckhunter.rb
].each { |f| load File.join(ROOT, f) }

# ---- test actions ----
$marked_dead_calls = []

class MarkedDeadProbeAction < Shiva::Action
  def priority; 0; end
  def available?(_foe); true; end
  def apply; $marked_dead_calls << :probe; end
end

class EnvFoeStub
  attr_accessor :foe

  def initialize(foe); @foe = foe; end
end

class EnvFoeAction < Shiva::Action
  def apply; $marked_dead_calls << :env_foe; end
end

class TestMarkedDead < Minitest::Test
  include TestStubHelpers

  def setup
    @orig_known = Shiva::Actions::Known.dup
    reset_lich_stubs
    $marked_dead_calls = []
    $shiva_step_loaded = true
    $bigshot_should_rest = false
    GameObj.targets = [FakeFoe.new(id: 1, noun: "human", status: [], tall: true)]
    Group.empty = true
    $buckhunter_dead_ids = nil
  end

  def teardown
    $buckhunter_dead_ids = nil
    Shiva::Actions::Known.replace(@orig_known)
  end

  def test_marked_dead_true_false_expired
    $buckhunter_dead_ids = { "1" => Time.now }
    assert Shiva.marked_dead?(1)
    assert Shiva.marked_dead?("1")
    refute Shiva.marked_dead?(2)

    $buckhunter_dead_ids = { "1" => Time.now - 601 }
    refute Shiva.marked_dead?(1)

    $buckhunter_dead_ids = { "1" => Time.now - 599 }
    assert Shiva.marked_dead?(1)

    $buckhunter_dead_ids = nil
    refute Shiva.marked_dead?(1)
  end

  def test_step_filters_marked_dead_foe
    $buckhunter_dead_ids = { "1" => Time.now }
    Shiva::Actions::Known.clear
    Shiva::Actions.register(MarkedDeadProbeAction)
    Shiva::Environment.find(:buckhunter).reset!
    Shiva.step
    assert_equal [], $marked_dead_calls
  end

  def test_actions_call_skips_apply_for_marked_foe
    $buckhunter_dead_ids = { "9" => Time.now }
    foe = FakeFoe.new(id: 9, noun: "human", status: [])
    action = EnvFoeAction.new(EnvFoeStub.new(foe))
    result = Shiva::Action.call(action)
    assert_equal :noop, result
    assert_equal [], $marked_dead_calls
  end

  def test_actions_call_applies_for_unmarked_foe
    foe = FakeFoe.new(id: 9, noun: "human", status: [])
    action = EnvFoeAction.new(EnvFoeStub.new(foe))
    Shiva::Action.call(action)
    assert_equal [:env_foe], $marked_dead_calls
  end
end
