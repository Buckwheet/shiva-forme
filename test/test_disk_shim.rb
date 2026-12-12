require "minitest/autorun"

def make_lich_stub
  lich = Module.new
  gemstone = Module.new
  disk = Class.new
  disk.define_singleton_method(:mine) { :lich_disk }
  gemstone.const_set(:Disk, disk)
  lich.const_set(:Gemstone, gemstone)
  Object.const_set(:Lich, lich)
end

class TestDiskShim < Minitest::Test
  def teardown
    Object.send(:remove_const, :Disk) if defined?(::Disk)
    Object.send(:remove_const, :Lich) if defined?(::Lich)
  end

  def test_shim_delegates_mine_to_lich_disk
    make_lich_stub
    Object.const_set(:Disk, Class.new)
    load File.expand_path("../util/disk_shim.rb", __dir__)
    assert_equal :lich_disk, ::Disk.mine
  end

  def test_shim_leaves_existing_mine_alone
    make_lich_stub
    Object.const_set(:Disk, Class.new)
    ::Disk.define_singleton_method(:mine) { :existing }
    load File.expand_path("../util/disk_shim.rb", __dir__)
    assert_equal :existing, ::Disk.mine
  end
end
