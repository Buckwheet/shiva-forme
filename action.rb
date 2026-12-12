module Shiva
  class Action
    def self.inherited(action)
      Actions.register(action)
    end

    def self.role
      :damage
    end
    
    def self.call(action, *args)
      begin
        exit if dead?
        return if action == :noop
        foe = (action.respond_to?(:env) && action.env ? action.env.foe : nil) rescue nil
        if foe && Shiva.marked_dead?(foe.id)
          return :noop
        end
        if action.method(:apply).arity > 0
          action.apply(*args)
        else
          action.apply
        end
      rescue => exception
        Log.out(exception)
      end
    end

    attr_reader :env
    def initialize(env)
      @env = env
    end

    def to_s
      self.to_sym.to_s
    end

    def inspect
      self.to_s
    end

    def tags
      self.class.instance_variable_get(:@tags) || []
    end

    def to_sym
      self.class.name.split("::").last.downcase.to_sym
    end
  end
end