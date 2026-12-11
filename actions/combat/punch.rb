module Shiva
  class Punch < Action
    def priority
      90
    end

    def available?(foe)
      not foe.nil? and Tactic.uac?
    end

    def apply(foe)
      waitrt?
      fput "punch #%s" % foe.id
    end
  end
end
