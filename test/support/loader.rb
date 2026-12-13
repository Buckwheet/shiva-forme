require "minitest/autorun"
require_relative "lich_stubs"
require_relative "fake_foe"

ROOT = File.expand_path("../..", __dir__) unless defined?(ROOT)
%w[
  priority.rb
  action.rb
  actions.rb
  actions/combat/cripple.rb
  actions/combat/flurry.rb
  actions/combat/feint.rb
  actions/combat/tackle.rb
  actions/combat/staggering-blow.rb
  actions/combat/haymaker.rb
  actions/combat/dirtkick.rb
  actions/combat/groin-kick.rb
  actions/combat/sucker-punch.rb
  actions/combat/berserk.rb
  actions/combat/shield-throw.rb
  actions/combat/punch.rb
  actions/combat/shield-strike.rb
  actions/combat/sunder-shield.rb
  actions/combat/shield-charge.rb
  actions/combat/shield-pin.rb
  actions/combat/steely-resolve.rb
  actions/combat/twin-hammerfists.rb
  actions/combat/leap-attack.rb
  actions/combat/coup-de-grace.rb
  actions/combat/true-strike.rb
  actions/combat/spin-attack.rb
  actions/combat/surge-of-strength.rb
  actions/meta/warcry-shout.rb
  actions/meta/geospite.rb
  actions/meta/unearthly-chains.rb
  actions/meta/evanescent-possession.rb
].each {|f| load File.join(ROOT, f) }
