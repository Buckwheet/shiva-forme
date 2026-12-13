require_relative 'support/loader'

module Log
  def self.out(*_args); end
end

require 'tmpdir'
require 'fileutils'
tmp_home = Dir.mktmpdir
FileUtils.mkdir_p(File.join(tmp_home, 'gemstone', 'shiva'))
File.write(File.join(tmp_home, 'gemstone', 'shiva', 'action.rb'), '')
File.write(File.join(tmp_home, 'gemstone', 'shiva', 'actions.rb'), '')
orig_home = ENV['HOME']
ENV['HOME'] = tmp_home
$LOADED_FEATURES << File.expand_path('../config.rb', __dir__)
module Shiva
  module Config
    def self.init!; end
  end
end
require_relative '../shiva'
ENV['HOME'] = orig_home

# ---- stubs for the step-relevant globals ----
module Shiva
  module Armor
    def self.init; end
  end

  class Environment
    def self.find(_name)
      nil
    end
  end
end

class LoadOnceTest < Minitest::Test
  def setup
    $shiva_step_loaded = nil
    $shiva_load_ms = nil
    @orig_find = Shiva::Environment.method(:find)
    Shiva::Environment.define_singleton_method(:find) { |_name| nil }
  end

  def teardown
    $shiva_step_loaded = nil
    $shiva_load_ms = nil
    Shiva::Environment.define_singleton_method(:find, @orig_find) if @orig_find
  end

  def test_files_excludes_test_tools_docs
    tmp = Dir.mktmpdir
    FileUtils.mkdir_p(File.join(tmp, 'test'))
    FileUtils.mkdir_p(File.join(tmp, 'tools'))
    FileUtils.mkdir_p(File.join(tmp, 'docs'))
    FileUtils.mkdir_p(File.join(tmp, 'util'))
    FileUtils.mkdir_p(File.join(tmp, 'environments'))
    File.write(File.join(tmp, 'test', 'a.rb'), '')
    File.write(File.join(tmp, 'tools', 'b.rb'), '')
    File.write(File.join(tmp, 'docs', 'c.rb'), '')
    File.write(File.join(tmp, 'util', 'd.rb'), '')
    File.write(File.join(tmp, 'environments', 'e.rb'), '')
    orig_root = Shiva.method(:root)
    Shiva.define_singleton_method(:root) { tmp }
    files = Shiva.files
    assert(files.none? { |f| f.include?('/test/') || f.include?('/tools/') || f.include?('/docs/') })
    assert(files.any? { |f| f.include?('/util/') })
    assert(files.any? { |f| f.include?('/environments/') })
  ensure
    Shiva.define_singleton_method(:root, orig_root)
  end

  def test_step_loads_modules_only_once
    calls = 0
    orig_load = Shiva.method(:load_all_modules)
    Shiva.define_singleton_method(:load_all_modules) { calls += 1 }
    Shiva.step
    Shiva.step
    assert_equal 1, calls
  ensure
    Shiva.define_singleton_method(:load_all_modules, orig_load)
  end

  def test_load_for_step_sets_globals
    calls = 0
    orig_load = Shiva.method(:load_all_modules)
    Shiva.define_singleton_method(:load_all_modules) { calls += 1 }
    Shiva.load_for_step
    assert_equal true, $shiva_step_loaded
    assert_kind_of Integer, $shiva_load_ms
  ensure
    Shiva.define_singleton_method(:load_all_modules, orig_load)
  end
end
