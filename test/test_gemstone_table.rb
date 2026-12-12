require "minitest/autorun"
require_relative "../util/gemstones"

class TestGemstoneTable < Minitest::Test
  FIXTURE = File.join(__dir__, "fixtures", "gem_outputs.txt")

  def block(name)
    File.read(FIXTURE).split(/^## /).find { |b| b.start_with?(name) }
  end

  def setup
    Shiva::Gemstones.reset!
  end

  def test_table_has_108_rows
    assert_equal 108, Shiva::Gemstones.table.length
  end

  def test_info_by_mnemonic
    assert_equal "Geomancer's Spite", Shiva::Gemstones.info("geospite")[:name]
  end

  def test_info_by_name_passive
    assert_equal "passive", Shiva::Gemstones.info("Reckless Precision")[:type]
  end

  def test_activated
    assert Shiva::Gemstones.activated?("unearthchains")
  end

  def test_cooldown_seconds
    assert_equal 180, Shiva::Gemstones.cooldown_seconds("geospite")
    assert_equal 30, Shiva::Gemstones.cooldown_seconds("arcaneopus", 3)
    assert_equal 3600, Shiva::Gemstones.cooldown_seconds("forceofwill", 5)
  end

  def test_equipped_via_mnemonic
    Shiva::Gemstones.load!(block("Bopkin").lines.to_a)
    assert Shiva::Gemstones.equipped?("stormofrage")
  end
end
