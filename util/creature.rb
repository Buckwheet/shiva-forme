require_relative "hook"
class Creature
  module Nouns
    Tall = /golem|mastodon|troll|hinterboar|titan|gigas|massive\s|mammoth|yeti|grahnk|giant\b|cyclops|monstrosity|construct|automaton/
  end

  @flying_ids = {}

  def self.mark_flying(id)
    @flying_ids ||= {}
    @flying_ids[id] = Time.now
  end

  def self.flying_id?(id)
    @flying_ids ||= {}
    marked = @flying_ids[id]
    return false if marked.nil?
    return false if Time.now - marked >= 120
    true
  end

  def self.flying?(foe)
    foe.status.include?(:flying) or foe.status.include?("flying") or flying_id?(foe.id)
  end

  def tall?
    return false if self.prone?
    return false if self.status.include?(:frozen)
    self.name =~ Nouns::Tall
  end

  def effects
    return self.status unless defined? CreatureEffects
    self.status + CreatureEffects.lookup(self.id)
  end

  def cutthroat?
    self.effects.include?(:cutthroat)
  end

  def flying?
    Creature.flying?(self)
  end
end

if defined?(DownstreamHook)
  Shiva::Hook.register("flying-aim") do |line|
    if line =~ /You cannot aim that high!/
      begin
        target = GameObj.targets.to_a.first
        Creature.mark_flying(target.id) if target
      rescue StandardError
        nil
      end
    end
    line
  end
end
