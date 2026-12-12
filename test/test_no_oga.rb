require_relative 'support/loader'

require 'find'

class TestNoOga < Minitest::Test
  def test_no_oga_require_outside_test_dir
    root = File.expand_path('..', __dir__)
    offenders = []
    Find.find(root) do |path|
      next unless File.file?(path)
      next unless path.end_with?('.rb', '.lic')
      rel = path.sub("#{root}/", '')
      next if rel == 'test' || rel.start_with?('test/')
      next if rel.start_with?('.git/')
      content = File.read(path, mode: "rb")
      offenders << rel if content =~ /require\s+['"]oga['"]/
    end
    assert_empty offenders
  end
end
