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

module Room
  class FakeRoom
    def id; 42; end
  end

  def self.current; FakeRoom.new; end
end

module Char
  def self.name; "TestChar"; end
  def self.mana; 77; end
end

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

# ---- load the step-relevant files ----
%w[
  environment.rb
  stages/main.rb
  util/step_log.rb
  environments/buckhunter.rb
].each { |f| load File.join(ROOT, f) }

# ---- test actions ----
$shiva_step_calls = []

class StepLogProbeAction < Shiva::Action
  def priority; 0; end
  def available?(_foe); true; end
  def apply; $shiva_step_calls << :probe; end
end

class StepLogSafeAction < Shiva::Action
  def priority; 1; end
  def available?(_foe); true; end
  def apply; $shiva_step_calls << :safe; end
end

class StepLogTest < Minitest::Test
  include TestStubHelpers

  def setup
    @orig_known = Shiva::Actions::Known.dup
    reset_lich_stubs
    $shiva_step_calls = []
    $shiva_step_loaded = true
    $bigshot_should_rest = false
    GameObj.targets = [FakeFoe.new(id: 1, noun: "human", status: [], tall: true)]
    Group.empty = true
    @tmp_log = Dir.mktmpdir
    if defined?(LOG_DIR)
      Object.send(:remove_const, :LOG_DIR)
    end
    if defined?(DATA_DIR)
      Object.send(:remove_const, :DATA_DIR)
    end
    Object.const_set(:DATA_DIR, @tmp_log)
  end

  def teardown
    Shiva::Actions::Known.replace(@orig_known)
  end

  def register_actions(*classes)
    Shiva::Actions::Known.clear
    classes.each { |c| Shiva::Actions.register(c) }
    Shiva::Environment.find(:buckhunter).reset!
  end

  def log_lines
    path = File.join(DATA_DIR, "debug", "GSIV-TestChar", "shiva_step.log")
    return [] unless File.exist?(path)
    File.readlines(path).map { |l| JSON.parse(l) }
  end

  def test_step_appends_one_json_line_with_keys
    register_actions(StepLogProbeAction, StepLogSafeAction)
    Shiva.step
    lines = log_lines
    assert_equal 1, lines.length
    line = lines.first
    %w[char room action target stamina mana priority skipped ts].each do |k|
      assert line.key?(k), "missing key #{k}"
    end
    assert_equal "TestChar", line["char"]
    assert_equal 42, line["room"]
    assert_equal "steplogprobeaction", line["action"]
    assert_equal({ "id" => 1, "noun" => "human", "status" => [] }, line["target"])
    assert_equal 100, line["stamina"]
    assert_equal 77, line["mana"]
    assert_equal 0, line["priority"]
    assert_equal 1, line["skipped"].length
    assert_equal "steplogsafeaction", line["skipped"].first["action"]
    assert_equal 1, line["skipped"].first["priority"]
  end

  def test_write_error_does_not_raise
    register_actions(StepLogProbeAction)
    # make the log directory unwritable: point DATA_DIR at a regular file
    file = File.join(@tmp_log, "not_a_dir")
    File.write(file, "x")
    Object.send(:remove_const, :DATA_DIR) if defined?(DATA_DIR)
    Object.const_set(:DATA_DIR, file)
    Shiva.step
  end
end

class TestStepLogWriteRaise < Minitest::Test
  include TestStubHelpers

  def setup
    @orig_known = Shiva::Actions::Known.dup
    reset_lich_stubs
    $shiva_step_calls = []
    $shiva_step_loaded = true
    $bigshot_should_rest = false
    GameObj.targets = [FakeFoe.new(id: 1, noun: "human", status: [], tall: true)]
    Group.empty = true
  end

  def teardown
    Shiva::Actions::Known.replace(@orig_known)
  end

  def test_step_swallows_step_log_write_errors
    Shiva::Actions::Known.clear
    Shiva::Actions.register(StepLogProbeAction)
    Shiva::Environment.find(:buckhunter).reset!
    orig = Shiva::StepLog.method(:write)
    Shiva::StepLog.define_singleton_method(:write) { raise "boom" }
    begin
      Shiva.step
    ensure
      Shiva::StepLog.define_singleton_method(:write, orig)
    end
  end
end
