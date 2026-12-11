require_relative "support/loader"

module XMLData
  def self.room_id
    $xml_room_id
  end
end

module LogStub
  def self.out(*); end
end
Log = LogStub

def waitcastrt?; end
def multifput(*args); $multifput_calls << args; end
def percentmana; $percentmana; end
def checkprep; $checkprep; end
def dothistimeout(*args)
  $dothistimeout_calls << args
  $dothistimeout_return
end

load File.expand_path("../actions/combat/sonic-disruption.rb", __dir__)

class TestSonicClosed < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    $xml_room_id = 42
    $percentmana = 70
    $checkprep = "None"
    $dothistimeout_calls = []
    $dothistimeout_return = nil
    $multifput_calls = []
    $shiva_sonic_min_mana = nil
    Spell[1030].known = true
  end

  def teardown
    $shiva_sonic_min_mana = nil
  end

  def env(foes:, name: :main)
    FakeEnv.new(name: name, foes: foes)
  end

  def foe(id: 1, noun: "human")
    FakeFoe.new(id: id, noun: noun)
  end

  def test_available_with_single_foe_above_floor
    action = Shiva::SonicDisruption.new(env(foes: [foe]))
    assert action.available?(foe)
  end

  def test_unavailable_with_single_foe_below_floor
    $percentmana = 50
    action = Shiva::SonicDisruption.new(env(foes: [foe]))
    refute action.available?(foe)
  end

  def test_min_mana_global_override
    $shiva_sonic_min_mana = 80
    $percentmana = 70
    action = Shiva::SonicDisruption.new(env(foes: [foe]))
    refute action.available?(foe)
    $percentmana = 90
    assert action.available?(foe)
  end

  def test_available_with_two_foes
    action = Shiva::SonicDisruption.new(env(foes: [foe(id: 1), foe(id: 2)]))
    assert action.available?(foe)
  end

  def test_single_foe_casts_closed_form
    $dothistimeout_return = "You weave another verse into your harmony"
    action = Shiva::SonicDisruption.new(env(foes: [foe(id: 7)]))
    action.apply(foe(id: 7))
    assert($dothistimeout_calls.any? { |c| c.first.to_s.include?("incant 1030 closed #7") })
  end

  def test_two_foes_cast_open_in_normal_mode
    action = Shiva::SonicDisruption.new(env(foes: [foe(id: 1), foe(id: 2)]))
    action.apply(foe(id: 1))
    assert($fput_calls.flatten.any? { |c| c.to_s.include?("incant 1030 open") })
    refute $multifput_calls.any?
  end

  def test_two_foes_keep_prep_cast_in_duskruin_mode
    action = Shiva::SonicDisruption.new(env(foes: [foe(id: 1), foe(id: 2)], name: :duskruin))
    action.apply(foe(id: 1))
    assert $multifput_calls.any?
    refute($fput_calls.flatten.any? { |c| c.to_s.include?("incant 1030 open") })
  end
end
