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

load File.expand_path("../actions/combat/sonic-disruption.rb", __dir__)

class TestSonicClosed < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    $xml_room_id = 42
    $percentmana = 70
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
    calls = []
    action = Shiva::SonicDisruption.new(env(foes: [foe(id: 7)]))
    seen_target = nil
    action.define_singleton_method(:dothistimeout) do |*args|
      seen_target = $fput_calls.flatten.include?("target #7")
      calls << args
      "You weave another verse into your harmony"
    end
    action.apply(foe(id: 7))
    assert seen_target && $fput_calls.flatten.first == "target #7" && calls.first[0] == "incant 1030 closed"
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
