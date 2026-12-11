require "json"
require "fileutils"

module Shiva
  module StepLog
    def self.write(hash)
      dir = defined?(LOG_DIR) ? LOG_DIR : DATA_DIR
      path = File.join(dir, "debug", "GSIV-#{Char.name}", "shiva_step.log")
      FileUtils.mkdir_p(File.dirname(path))
      File.open(path, "a") do |f|
        f.puts(hash.merge(ts: Time.now.strftime("%Y-%m-%d %H:%M:%S.%L")).to_json)
      end
      nil
    rescue => e
      nil
    end
  end
end
