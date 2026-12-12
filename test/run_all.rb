require_relative "test_brooch_of_lumnis"
Dir[File.join(__dir__, "test_*.rb")].sort.each {|f| require f }
