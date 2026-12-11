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

class GroupStub
  def leader?; false; end
end

# ---- load shiva.rb (skip its config require and bottom-of-file imports) ----
require "tmpdir"
require "fileutils"
__tmp_home = Dir.mktmpdir
FileUtils.mkdir_p(File.join(__tmp_home, "gemstone", "shiva"))
File.write(File.join(__tmp_home, "gemstone", "shiva", "action.rb"), "")
File.write(File.join(__tmp_home, "gemstone", "shiva", "actions.rb"), "")
__orig_home = ENV["HOME"]
ENV["HOME"] = __tmp_home
$LOADED_FEATURES << File.expand_path("../config.rb", __dir__)
module Shiva
  module Config
    def self.init!; end
  end
end
require_relative "../shiva"
ENV["HOME"] = __orig_home

# ---- load the step-relevant files ----
%w[
  environment.rb
  stages/main.rb
  environments/buckhunter.rb
].each {|f| load File.join(ROOT, f) }

# ---- test actions ----
$shiva_step_calls = []

class StepProbeAction < Shiva::Action
  def priority; 0; end
  def available?(_foe); true; end
  def apply; $shiva_step_calls << :probe; end
end

class StepSafeAction < Shiva::Action
  def priority; 1; end
  def available?(_foe); true; end
  def apply; $shiva_step_calls << :safe; end
end

class StepUnsafeAction < Shiva::Action
  def self.step_unsafe?; true; end
  def priority; -100; end
  def available?(_foe); true; end
  def apply; $shiva_step_calls << :unsafe; end
end

class TestStep < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    $shiva_step_calls = []
    $shiva_step_loaded = true
    $bigshot_should_rest = false
    GameObj.targets = [FakeFoe.new(id: 1, noun: "human", status: [], tall: true)]
    Group.empty = true
  end

  def register_actions(*classes)
    Shiva::Actions::Known.clear
    classes.each {|c| Shiva::Actions.register(c) }
    Shiva::Environment.find(:buckhunter).reset!
  end

  def test_step_returns_without_acting_when_bigshot_should_rest
    register_actions(StepProbeAction)
    $bigshot_should_rest = true
    Shiva.step
    assert_equal [], $shiva_step_calls
  end

  def test_step_returns_when_no_live_target
    register_actions(StepProbeAction)
    GameObj.targets = []
    Shiva.step
    assert_equal [], $shiva_step_calls

    GameObj.targets = [FakeFoe.new(id: 2, noun: "human", status: ["dead"])]
    Shiva.step
    assert_equal [], $shiva_step_calls

    GameObj.targets = [FakeFoe.new(id: 3, noun: "human", status: ["gone"])]
    Shiva.step
    assert_equal [], $shiva_step_calls
  end

  def test_step_calls_exactly_one_action
    register_actions(StepProbeAction)
    Shiva.step
    assert_equal [:probe], $shiva_step_calls
  end

  def test_step_never_selects_step_unsafe_action
    register_actions(StepUnsafeAction, StepSafeAction)
    Shiva.step
    assert_equal [:safe], $shiva_step_calls
  end

  def test_step_acts_as_follower_without_claim
    register_actions(StepProbeAction)
    Group.empty = false
    # Group.leader? is false and Lich::Claim is never defined: any claim
    # check would raise. Follower assistance must work regardless.
    Shiva.step
    assert_equal [:probe], $shiva_step_calls
  end
end
