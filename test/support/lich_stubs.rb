# Minimal stubs of Lich globals used by Shiva actions, for off-game tests.
# Every stub value is settable per test and reset in setup.
module Effects
  module Buffs
    @active = Set.new
    class << self
      attr_accessor :active
      def active?(name); @active.include?(name); end
    end
  end
  module Debuffs
    @active = Set.new
    class << self
      attr_accessor :active
      def active?(name); @active.include?(name); end
    end
  end
  module Cooldowns
    @active = Set.new
    class << self
      attr_accessor :active
      def active?(name); @active.include?(name); end
    end
  end
end

class SpellStub
  def initialize(active: false, known: false)
    @active = active
    @known = known
  end
  attr_accessor :active, :known
  def active?; @active; end
  def known?; @known; end
end

class SpellStubs
  def initialize
    @spells = {}
  end
  def [](key)
    @spells[key] ||= SpellStub.new
  end
  def reset!
    @spells.clear
  end
end
Spell = SpellStubs.new

class CManStub
  def initialize
    @values = Hash.new(0)
  end
  def method_missing(name, *args)
    if name.to_s.end_with?("=")
      @values[name.to_s.chomp("=").to_sym] = args[0]
      return args[0]
    end
    return @values[name] if args.empty?
    @values[name] = args[0]
  end
  def respond_to_missing?(_name, _include_private = false); true; end
  def reset!
    @values.clear
  end
end
CMan = CManStub.new

class ShieldStub
  def initialize
    @values = Hash.new(0)
  end
  def method_missing(name, *args)
    if name.to_s.end_with?("=")
      @values[name.to_s.chomp("=").to_sym] = args[0]
      return args[0]
    end
    return @values[name] if args.empty?
    @values[name] = args[0]
  end
  def respond_to_missing?(_name, _include_private = false); true; end
  def reset!
    @values.clear
  end
end
Shield = ShieldStub.new

class WeaponStub
  def initialize
    @values = Hash.new(0)
  end
  def method_missing(name, *args)
    if name.to_s.end_with?("=")
      @values[name.to_s.chomp("=").to_sym] = args[0]
      return args[0]
    end
    return @values[name] if args.empty?
    @values[name] = args[0]
  end
  def respond_to_missing?(_name, _include_private = false); true; end
  def reset!
    @values.clear
  end
end
Weapon = WeaponStub.new

class TacticStub
  def initialize
    @flags = Hash.new(false)
  end
  def method_missing(name, *args)
    return @flags[name] if args.empty?
    @flags[name] = args[0]
  end
  def respond_to_missing?(_name, _include_private = false); true; end
  def set(name, value)
    @flags[name] = value
  end
  def reset!
    @flags.clear
  end
end
Tactic = TacticStub.new

class GroupStub
  def initialize
    @empty = true
  end
  attr_accessor :empty
  def empty?; @empty; end
  def reset!
    @empty = true
  end
end
Group = GroupStub.new

module Char
  class << self
    attr_accessor :stamina, :prof, :mana
    def reset!
      @stamina = 100
      @prof = "Warrior"
      @mana = 100
    end
  end
end
Char.reset!

class WarcryStub
  def initialize
    @values = Hash.new(0)
    @available = false
  end
  def [](key)
    @values[key] ||= 0
  end
  def []=(key, value)
    @values[key] = value
  end
  def available?(_key)
    @available
  end
  attr_accessor :available
  def reset!
    @values.clear
    @available = false
  end
end
Warcry = WarcryStub.new

# Settable globals
$checkstamina = 100
$checkrt = 0
$hidden = false
$muckled = false
$stunned = false
$checkstance = nil

def checkstamina; $checkstamina; end
def checkrt; $checkrt; end
def hidden?; $hidden; end
def muckled?; $muckled; end
def stunned?; $stunned; end
def group_empty?; Group.empty?; end
def checkstamina=(v); $checkstamina = v; end
def checkstance; $checkstance; end
def checkstance=(v); $checkstance = v; end

$get_lines = nil
$fput_calls = []
$put_calls = []

def fput(*args); $fput_calls << args; end
def put(*args); $put_calls << args; end
def clear; end
def get?(*_args)
  return nil if $get_lines.nil?
  $get_lines.empty? ? nil : $get_lines.shift
end
def waitrt?; end
def percentmana; $percentmana; end
def waitcastrt?; end
def checkprep; $checkprep; end
def dothistimeout(*_args); $dothistimeout_result; end
def multifput(*args); ($multifput_calls ||= []) << args; end
def wait_until(*); end
def wait_while(*); end

class TimerStub
  def self.await(*); end
end
Timer = TimerStub

class StanceStub
  def self.offensive; end
end
Stance = StanceStub

# Deterministic rand: returns $rand_value (default 0.5) for no-arg, else 0 for n.
module RandStub
  def rand(*args)
    return 0 if args.length == 1 && args[0].is_a?(Integer)
    $rand_value
  end
end
Kernel.prepend(RandStub)

module TestStubHelpers
  def reset_lich_stubs
    Effects::Buffs.active = Set.new
    Effects::Debuffs.active = Set.new
    Effects::Cooldowns.active = Set.new
    Spell.reset!
    CMan.reset!
    Shield.reset!
    Weapon.reset!
    Tactic.reset!
    Group.reset!
    Warcry.reset!
    Char.reset!
    $checkstamina = 100
    $checkrt = 0
    $hidden = false
    $muckled = false
    $stunned = false
    $checkstance = nil
    $rand_value = 0.5
    $get_lines = nil
    $fput_calls = []
    $put_calls = []
    $multifput_calls = []
    $dothistimeout_result = nil
    $checkprep = "None"
    $percentmana = 70
  end
end

# Set is needed for the stubs
require "set"
