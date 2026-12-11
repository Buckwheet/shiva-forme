class FakeFoe
  attr_accessor :id, :noun, :name, :status, :tall

  def initialize(id: 1, noun: "human", name: "Test Foe", status: [], tall: true)
    @id = id
    @noun = noun
    @name = name
    @status = status
    @tall = tall
  end

  def tall?
    @tall
  end

  def dead?
    status.include?("dead")
  end

  def gone?
    status.include?("gone")
  end
end

class FakeEnv
  attr_accessor :name, :seen, :foes

  def initialize(name: :main, foes: [], seen: [])
    @name = name
    @foes = foes
    @seen = seen
  end
end
