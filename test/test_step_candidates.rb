require_relative "support/loader"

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

%w[
  environment.rb
  stages/main.rb
  environments/buckhunter.rb
].each { |f| load File.join(ROOT, f) }

class CandAAction < Shiva::Action
  def priority; 10; end
  def available?(_foe); true; end
  def apply; end
end

class CandBAction < Shiva::Action
  def priority; 20; end
  def available?(_foe); true; end
  def apply; end
end

class CandCAction < Shiva::Action
  def priority; 30; end
  def available?(_foe); true; end
  def apply; end
end

class RaisingAvailableAction < Shiva::Action
  def priority; 15; end
  def available?(_foe); raise "boom"; end
  def apply; end
end

class UnsafeCandidateAction < Shiva::Action
  def self.step_unsafe?; true; end
  def priority; -100; end
  def available?(_foe); true; end
  def apply; end
end

class TestStepCandidates < Minitest::Test
  include TestStubHelpers

  def setup
    @orig_known = Shiva::Actions::Known.dup
    reset_lich_stubs
    $shiva_step_loaded = true
    $bigshot_should_rest = false
    GameObj.targets = [FakeFoe.new(id: 1, noun: "human", status: [], tall: true)]
    Group.empty = true
  end

  def teardown
    Shiva::Actions::Known.replace(@orig_known)
  end

  def env_for(*classes)
    Shiva::Actions::Known.clear
    classes.each { |c| Shiva::Actions.register(c) }
    env = Shiva::Environment.find(:buckhunter)
    env.reset!
    env.step_mode = true
    env
  end

  def test_candidates_ordered_chosen_first_skipped_rest
    env = env_for(CandCAction, CandAAction, CandBAction)
    candidates = Shiva.step_candidates(env)
    assert_equal([:candaaction, :candbaction, :candcaction], candidates.map { |c| c[:action] })
    assert_equal([10, 20, 30], candidates.map { |c| c[:priority] })
    chosen = candidates.first
    skipped = candidates.reject { |c| c[:action] == chosen[:action] }
    assert_equal([:candbaction, :candcaction], skipped.map { |c| c[:action] })
    assert_equal([20, 30], skipped.map { |c| c[:priority] })
  end

  def test_raising_available_excluded_without_raising
    env = env_for(CandAAction, RaisingAvailableAction)
    candidates = Shiva.step_candidates(env)
    assert_equal([:candaaction], candidates.map { |c| c[:action] })
  end

  def test_step_unsafe_excluded
    env = env_for(UnsafeCandidateAction, CandAAction)
    candidates = Shiva.step_candidates(env)
    assert_equal([:candaaction], candidates.map { |c| c[:action] })
  end
end
