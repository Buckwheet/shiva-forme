require "minitest/autorun"
require_relative "../util/gemstones"

class TestGemstones < Minitest::Test
  FIXTURE = File.join(__dir__, "fixtures", "gem_outputs.txt")

  def blocks
    File.read(FIXTURE).split(/^## /).reject { |b| b.strip.empty? }
  end

  def block(name)
    blocks.find { |b| b.start_with?(name) }
  end

  def setup
    Shiva::Gemstones.reset!
  end

  def test_alzaes_not_unlocked
    result = Shiva::Gemstones.parse(block("Alzaes").lines.to_a)
    assert_equal false, result[:unlocked]
    assert_equal [], result[:gems]
  end

  def test_bopkin_full_list
    result = Shiva::Gemstones.parse(block("Bopkin").lines.to_a)
    assert_equal true, result[:unlocked]
    assert_equal 6, result[:gems].length
    eq_props = result[:gems].select { |g| g[:equipped] }.flat_map { |g| g[:properties].map { |p| p[:name] } }
    assert_equal ["Storm of Rage", "Hinterwilds: Warden of the Damned", "Taste of Brutality"], eq_props

    Shiva::Gemstones.load!(block("Bopkin").lines.to_a)
    assert_equal 1, Shiva::Gemstones.rank("Storm of Rage")
    assert_nil Shiva::Gemstones.rank("Elemental Resonance")
    refute Shiva::Gemstones.equipped?("Elemental Resonance")
  end

  def test_avrian_max_3
    result = Shiva::Gemstones.parse(block("Avrian").lines.to_a)
    assert_equal 3, result[:gems][1][:properties][0][:max]
  end

  def test_classify_reply
    block_txt = block("Activation failures")
    assert_equal :not_equipped, Shiva::Gemstones.classify_reply("You don't have that property equipped.")
    assert_equal :not_activated, Shiva::Gemstones.classify_reply("'Reckless Precision' is not an activated property.")
    assert_equal :locked, Shiva::Gemstones.classify_reply("You have not yet unlocked Gemstones.")
    assert_equal :cooldown, Shiva::Gemstones.classify_reply("That property isn't ready yet.")
    assert_equal :unknown, Shiva::Gemstones.classify_reply("something else")
    assert_equal :none, Shiva::Gemstones.classify_reply(nil)
    assert_equal :not_equipped, Shiva::Gemstones.classify_reply(block_txt)
  end

  def test_mark_unusable
    Shiva::Gemstones.load!(block("Bopkin").lines.to_a)
    assert Shiva::Gemstones.equipped?("Storm of Rage")
    Shiva::Gemstones.mark_unusable("Storm of Rage")
    assert Shiva::Gemstones.unusable?("Storm of Rage")
    refute Shiva::Gemstones.equipped?("Storm of Rage")
  end
end
