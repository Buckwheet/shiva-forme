require_relative "support/loader"

module Log
  def self.out(*_args); end
end

module Shiva
  module Config
    def self.axp; 0; end
    def self.exp; 0; end
  end
end

require_relative "../util/axp"
load File.join(ROOT, "actions/meta/brooch-of-lumnis.rb")

module GameObj
  Brooch = Struct.new(:name, :id)
  @inv = [Brooch.new("quintuple orb brooch", 42)]
  class << self
    attr_accessor :inv
  end
end

module Script
  @started = []
  class << self
    attr_accessor :started

    def start(name); @started << name; end
    def running?(_name); false; end

    def current
      Struct.new(:vars).new([])
    end
  end
end

def percentmind; 100; end

$dothistimeout_return = nil
def dothistimeout(*_args)
  $dothistimeout_return
end

class TestBroochOfLumnis < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    Shiva::BroochOfLumnis.class_variable_set(:@@used, false)
    Shiva::BroochOfLumnis.class_variable_set(:@@planar_used, false)
    Script.started = []
    GameObj.inv = [GameObj::Brooch.new("quintuple orb brooch", 42)]
    $dothistimeout_return = nil
  end

  def today
    Time.now.day.to_s + ":" + Time.now.month.to_s
  end

  def test_feeling_fades_line_marks_used
    $dothistimeout_return = "You trace the central orb of red in your brooch and your fingertips begin to tingle, but the feeling quickly fades."
    Shiva::BroochOfLumnis.new(nil).apply
    assert_equal today, Shiva::BroochOfLumnis.used?
    refute Shiva::BroochOfLumnis.new(nil).available?
  end

  def test_nil_reply_marks_used
    $dothistimeout_return = nil
    Shiva::BroochOfLumnis.new(nil).apply
    assert_equal today, Shiva::BroochOfLumnis.used?
  end

  def test_ok_reply_leaves_used_false
    $dothistimeout_return = "Within seconds, you feel Lumnis' Vigor course through your veins."
    Shiva::BroochOfLumnis.new(nil).apply
    refute Shiva::BroochOfLumnis.used?.eql?(today)
  end
end
