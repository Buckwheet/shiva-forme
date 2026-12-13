require 'minitest/autorun'
require 'open3'

ROOT = File.expand_path('..', __dir__) unless defined?(ROOT)

STUB_SNIPPET = <<~RUBY
  module DownstreamHook
    def self.add(name, prc); end
    def self.remove(name); end
    def self.list; []; end
  end

  def before_dying(&block); end

  load ARGV[0]
  abort "Shiva::Hook not defined" unless defined?(Shiva::Hook)
  puts "Shiva::Hook defined"
RUBY

class TestHookLoadOrder < Minitest::Test
  %w[util/creature_traits.rb util/creature.rb util/warrior.rb].each do |file|
    define_method("test_#{file.gsub(/\W/, '_')}_loads_hook_first") do
      out, err, status = Open3.capture3(
        'ruby', '-e', STUB_SNIPPET, File.join(ROOT, file)
      )
      assert status.success?, "expected exit 0 for #{file}: #{err}"
      assert_includes out, 'Shiva::Hook defined'
    end
  end
end
