require "minitest/autorun"
require_relative "lich_stubs"
require_relative "fake_foe"

ROOT = File.expand_path("../..", __dir__)
%w[
  priority.rb
  action.rb
  actions.rb
  actions/combat/cripple.rb
  actions/combat/flurry.rb
  actions/combat/feint.rb
  actions/combat/tackle.rb
  actions/combat/berserk.rb
  actions/combat/shield-throw.rb
  actions/combat/punch.rb
  actions/combat/shield-strike.rb
  actions/meta/warcry-shout.rb
  actions/meta/geospite.rb
  actions/meta/unearthly-chains.rb
  actions/meta/evanescent-possession.rb
].each {|f| load File.join(ROOT, f) }
