require "minitest/autorun"
require_relative "support/loader"
require_relative "../util/gemstones"

class TestGemActions < Minitest::Test
  include TestStubHelpers

  FIXTURE = File.join(__dir__, "fixtures", "gem_outputs.txt")

  def block(name)
    File.read(FIXTURE).split(/^## /).find { |b| b.start_with?(name) }
  end

  def setup
    reset_lich_stubs
    Shiva::Gemstones.reset!
  end

  def foes(n)
    Array.new(n) { |i| FakeFoe.new(id: i + 1, noun: "human", status: [], tall: true) }
  end

  def env_with(n)
    FakeEnv.new(name: :main, foes: foes(n))
  end

  def test_bopkin_geospite_not_available_with_3_foes
    Shiva::Gemstones.load!(block("Bopkin").lines.to_a)
    assert_equal false, Shiva::Geospite.new(env_with(3)).available?
  end

  def test_geospite_available_with_2_foes_not_with_1
    Shiva::Gemstones.load!(["Gemstone 1: a jewel (equipped)", "    * Geomancer's Spite (Rank 1 of 5)"])
    assert_equal true, Shiva::Geospite.new(env_with(2)).available?
    assert_equal false, Shiva::Geospite.new(env_with(1)).available?
  end

  def test_not_equipped_marks_unavailable
    Shiva::Gemstones.load!(["Gemstone 1: a jewel (equipped)", "    * Geomancer's Spite (Rank 1 of 5)"])
    action = Shiva::Geospite.new(env_with(2))
    assert_equal true, action.available?
    $dothistimeout_result = "You don't have that property equipped."
    $dothistimeout_return = $dothistimeout_result
    assert_equal :not_equipped, action.apply
    assert_equal false, action.available?
  end

  def test_alzaes_none_available
    Shiva::Gemstones.load!(block("Alzaes").lines.to_a)
    env = env_with(3)
    assert_equal false, Shiva::Geospite.new(env).available?
    assert_equal false, Shiva::UnearthlyChains.new(env).available?
    assert_equal false, Shiva::EvanescentPossession.new(env).available?
  end
end
