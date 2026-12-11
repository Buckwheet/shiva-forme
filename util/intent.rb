module Shiva
  module Intent
    def self.data
      return nil unless defined?($buckhunter_intent)
      $buckhunter_intent.is_a?(Hash) ? $buckhunter_intent : nil
    end

    def self.fresh?
      d = self.data
      return false if d.nil?
      ts = d[:ts] || d["ts"]
      return false unless ts.is_a?(Time)
      return false if Time.now - ts > 10
      room = d[:room] || d["room"]
      return false if room.nil?
      begin
        return false unless defined?(Room) && Room.current
        return false unless room.to_s == Room.current.id.to_s
      rescue StandardError
        return false
      end
      true
    end

    def self.priority_id
      d = self.data
      return nil if d.nil?
      d[:priority] || d["priority"]
    end

    def self.disabled_ids
      d = self.data
      return [] if d.nil?
      v = d[:disabled] || d["disabled"]
      v.is_a?(Array) ? v : []
    end
  end
end
