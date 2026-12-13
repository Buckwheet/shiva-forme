require_relative "support/loader"

%w[
  action.rb
  actions.rb
  util/warrior.rb
  actions/warrior/warcry-yowlp.rb
  actions/warrior/bellow-all.rb
  actions/warrior/bellow-single.rb
  actions/warrior/growl.rb
  actions/warrior/fury.rb
  actions/warrior/disarm.rb
  actions/warrior/shield-trample.rb
  actions/warrior/riposte.rb
  actions/warrior/overpower.rb
  actions/warrior/reverse-strike.rb
  actions/combat/berserk.rb
  actions/combat/kill.rb
].each { |f| load File.join(ROOT, f) unless f == "util/warrior.rb" && defined?(Shiva::Warrior) }

module Shiva
  module Config
    @warrior_override = nil
    class << self
      attr_accessor :warrior_override
    end
    def self.warrior
      @warrior_override || {}
    end
  end
end

class TestWarrior < Minitest::Test
  include TestStubHelpers

  def setup
    reset_lich_stubs
    Shiva::Warrior.clear_reaction_ready!
    Shiva::Warrior.clear_last_rolls!
    Shiva::Warrior.instance_variable_set(:@overexerted_until, Time.at(0))
    Shiva::Config.warrior_override = { enabled: true }
  end

  def teardown
    Shiva::Warrior.clear_reaction_ready!
    Shiva::Warrior.clear_last_rolls!
    Shiva::Config.warrior_override = nil
  end

  def enable_pack(overrides = {})
    Shiva::Config.warrior_override = { enabled: true }.merge(overrides)
  end

  def foe(name, status: [], id: 1)
    FakeFoe.new(id: id, noun: "human", name: name, status: status)
  end

  def test_can_afford_uses_reserve_floor
    Char.stamina = 40
    assert Shiva::Warrior.can_afford?(:cripple)
    Char.stamina = 30
    refute Shiva::Warrior.can_afford?(:cripple)
  end

  def test_can_afford_respects_buffer
    Char.stamina = 65
    assert Shiva::Warrior.can_afford?(:bellow_all, buffer: 45)
    Char.stamina = 60
    refute Shiva::Warrior.can_afford?(:bellow_all, buffer: 45)
  end

  def test_can_afford_false_when_overexerted
    Char.stamina = 0
    refute Shiva::Warrior.can_afford?(:cripple)
  end

  def test_threat_ordering_skald_valravn_golem
    skald = foe("Grim Gigas Skald")
    valravn = foe("Eyeless Black Valravn")
    golem = foe("Behemothic Gorefrost Golem")
    assert Shiva::Warrior.score_foe(skald) > Shiva::Warrior.score_foe(valravn)
    assert Shiva::Warrior.score_foe(valravn) > Shiva::Warrior.score_foe(golem)
  end

  def test_upright_beats_prone
    golem = foe("Behemothic Gorefrost Golem")
    skald = foe("Grim Gigas Skald", status: ["prone"])
    assert Shiva::Warrior.score_foe(golem) > Shiva::Warrior.score_foe(skald)
  end

  def test_danger_levels
    skald = foe("Grim Gigas Skald")
    golem = foe("Behemothic Gorefrost Golem")
    assert_equal :high, Shiva::Warrior.danger([skald, golem])
    assert_equal :low, Shiva::Warrior.danger([golem])
  end

  def test_bellow_all_available_with_two_upright_foes
    foes = [foe("Grim Gigas Skald", id: 1), foe("Eyeless Black Valravn", id: 2)]
    env = FakeEnv.new(name: :main, foes: foes)
    Char.stamina = 90
    assert Shiva::WarriorBellowAll.new(env).available?(foes.first)
  end

  def test_growl_when_below_floor
    golem = foe("Behemothic Gorefrost Golem")
    env = FakeEnv.new(name: :main, foes: [golem])
    Char.stamina = 20
    assert Shiva::WarriorGrowl.new(env).available?(golem)
  end

  def test_berserk_allowed_in_group_only_with_pack_enabled
    $stunned = true
    Group.empty = false
    CMan.berserk = 6
    Char.stamina = 40
    env = FakeEnv.new(name: :main, foes: [foe("Human")])

    Shiva::Config.warrior_override = { enabled: false }
    refute Shiva::Berserk.new(env).available?

    Shiva::Config.warrior_override = { enabled: true }
    assert Shiva::Berserk.new(env).available?
  end

  def test_reactions_never_available_without_configured_pattern
    foe = foe("Human")
    env = FakeEnv.new(name: :main, foes: [foe])
    enable_pack(reaction_prompt: nil)
    Shiva::Warrior.mark_reaction_ready!
    refute Shiva::WarriorRiposte.new(env).available?(foe)
    refute Shiva::WarriorOverpower.new(env).available?(foe)
    refute Shiva::WarriorReverseStrike.new(env).available?(foe)
  end

  def test_handle_line_sets_flag_with_configured_pattern_only
    enable_pack(reaction_prompt: nil)
    Shiva::Warrior.handle_line("You could use this opportunity to Riposte!")
    refute Shiva::Warrior.reaction_ready?

    enable_pack(reaction_prompt: /reaction ready/i)
    Shiva::Warrior.handle_line("reaction ready")
    assert Shiva::Warrior.reaction_ready?
  end

  def test_handle_line_default_pattern_matches_real_reaction_line
    enable_pack
    line = "You could use this opportunity to Riposte!"
    assert_equal line, Shiva::Warrior.handle_line(line)
    assert Shiva::Warrior.reaction_ready?
    assert_equal "riposte", Shiva::Warrior.offered_reaction
  end

  def test_handle_line_matches_tagged_line_with_crlf
    enable_pack
    line = "<pushBold/>You could use this opportunity to Riposte!<popBold/>\r\n"
    assert_equal line, Shiva::Warrior.handle_line(line)
    assert Shiva::Warrior.reaction_ready?
    assert_equal 'riposte', Shiva::Warrior.offered_reaction
  end

  def test_handle_line_ignores_other_tagged_text
    enable_pack
    line = "<pushBold/>Ebidi could use this opportunity to Riposte!<popBold/>\r\n"
    assert_equal line, Shiva::Warrior.handle_line(line)
    refute Shiva::Warrior.reaction_ready?
  end

  def test_handle_line_ignores_non_matching_lines
    enable_pack
    Shiva::Warrior.handle_line("Amazingly, you manage to parry the attack with your handaxe!")
    refute Shiva::Warrior.reaction_ready?
  end

  def test_reaction_flag_cleared_by_apply
    foe = foe("Human")
    env = FakeEnv.new(name: :main, foes: [foe])
    enable_pack
    Shiva::Warrior.handle_line("You could use this opportunity to Riposte!")
    assert Shiva::Warrior.reaction_ready?
    Shiva::WarriorRiposte.new(env).apply(foe)
    refute Shiva::Warrior.reaction_ready?
  end

  def test_reaction_flag_expires_after_five_seconds
    enable_pack
    Shiva::Warrior.handle_line("You could use this opportunity to Riposte!")
    assert Shiva::Warrior.reaction_ready?
    Shiva::Warrior.instance_variable_set(:@reaction_ready_at, Time.now - 6)
    refute Shiva::Warrior.reaction_ready?
  end

  def test_each_reaction_available_only_after_its_prompt
    foe = foe("Human")
    env = FakeEnv.new(name: :main, foes: [foe])
    enable_pack(weapon_mode: :thw)
    Shiva::Warrior.handle_line("You could use this opportunity to Overpower!")
    assert Shiva::WarriorOverpower.new(env).available?(foe)
    refute Shiva::WarriorReverseStrike.new(env).available?(foe)
    assert Shiva::WarriorRiposte.new(env).available?(foe) == false
  end

  def test_targeted_commands_include_hash_id
    foe = foe("Grim Gigas Skald", id: 42)
    env = FakeEnv.new(name: :main, foes: [foe])
    Char.stamina = 100

    Shiva::WarriorRiposte.new(env).apply(foe)
    assert($fput_calls.flatten.any? { |c| c.include?("riposte #42") })

    enable_pack(weapon_mode: :thw)
    Shiva::WarriorOverpower.new(env).apply(foe)
    assert($fput_calls.flatten.any? { |c| c.include?("overpower #42") })

    Shiva::WarriorReverseStrike.new(env).apply(foe)
    assert($fput_calls.flatten.any? { |c| c.include?("reversestrike #42") })

    $get_lines = ["Roundtime: 1"]
    Shiva::WarriorDisarm.new(env).apply(foe)
    assert($put_calls.flatten.any? { |c| c.include?("disarm #42") })

    $get_lines = ["Roundtime: 1"]
    Shiva::WarriorFury.new(env).apply(foe)
    assert($put_calls.flatten.any? { |c| c.include?("fury #42") })

    $get_lines = ["Roundtime: 1"]
    Shiva::WarriorShieldTrample.new(env).apply(foe)
    assert($put_calls.flatten.any? { |c| c.include?("trample #42") })

    $get_lines = ["Roundtime: 1"]
    Shiva::WarriorBellowSingle.new(env).apply(foe)
    assert($put_calls.flatten.any? { |c| c.include?("bellow #42") })

    $get_lines = ["Roundtime: 1"]
    Shiva::WarriorGrowl.new(env).apply(foe)
    assert($put_calls.flatten.any? { |c| c.include?("growl #42") })
  end

  def test_overexertion_line_makes_stamina_moves_unavailable
    foe = foe("Grim Gigas Skald")
    env = FakeEnv.new(name: :main, foes: [foe])
    Char.stamina = 100
    $get_lines = ["You hear a loud *POP* come from your muscles!", "Roundtime: 1"]
    Shiva::WarriorBellowSingle.new(env).apply(foe)
    assert Shiva::Warrior.overexerted?
    refute Shiva::WarriorBellowAll.new(env).available?(foe)
    refute Shiva::WarriorFury.new(env).available?(foe)
  end

  def test_bellow_and_growl_do_not_switch_to_offensive
    foe = foe("Grim Gigas Skald")
    env = FakeEnv.new(name: :main, foes: [foe])
    Char.stamina = 100
    $get_lines = ["Roundtime: 1"]
    Shiva::WarriorBellowSingle.new(env).apply(foe)
    $get_lines = ["Roundtime: 1"]
    Shiva::WarriorGrowl.new(env).apply(foe)
    refute($put_calls.flatten.any? { |c| c.include?("stance") })
  end

  def test_fury_enters_and_restores_stance
    foe = foe("Behemothic Gorefrost Golem")
    env = FakeEnv.new(name: :main, foes: [foe])
    Char.stamina = 100
    $get_lines = ["Roundtime: 1"]
    Shiva::WarriorFury.new(env).apply(foe)
    assert($put_calls.flatten.any? { |c| c.include?("stance offensive") })
    assert($put_calls.flatten.any? { |c| c.include?("stance guarded") })
  end

  def test_reactions_unavailable_when_flag_not_set
    foe = foe("Human")
    env = FakeEnv.new(name: :main, foes: [foe])
    enable_pack(reaction_prompt: /reaction ready/i)
    refute Shiva::WarriorRiposte.new(env).available?(foe)
  end

  def test_reactions_available_when_pattern_and_flag_set
    foe = foe("Human")
    env = FakeEnv.new(name: :main, foes: [foe])
    enable_pack(reaction_prompt: /reaction ready/i)
    Shiva::Warrior.mark_reaction_ready!
    assert Shiva::WarriorRiposte.new(env).available?(foe)
  end

  def test_track_attack_roll_own_attack_line
    Shiva::Warrior.handle_line('You swing your sword at <a exist="7" noun="human">skald</a>.')
    Shiva::Warrior.handle_line("  AS: +630 vs DS: +760 with AvD: +30 + d100 roll: +52 = +148")
    roll = Shiva::Warrior.last_roll(7)
    assert_equal 630, roll[:as]
    assert_equal 760, roll[:ds]
    assert_equal 30, roll[:avd]
  end

  def test_track_attack_roll_ignores_incoming_at_you
    Shiva::Warrior.handle_line('The skald attacks you at <a exist="7" noun="human">you</a>.')
    Shiva::Warrior.handle_line("  AS: +630 vs DS: +760 with AvD: +30 + d100 roll: +52 = +148")
    assert_nil Shiva::Warrior.last_roll(7)
  end

  def test_walled_boundary
    Shiva::Config.warrior_override = { enabled: true, wall_margin: 0 }
    walled_foe = foe("Grim Gigas Skald", id: 7)
    Shiva::Warrior.handle_line('You swing your sword at <a exist="7" noun="human">skald</a>.')
    Shiva::Warrior.handle_line("  AS: +630 vs DS: +760 with AvD: +30 + d100 roll: +52 = +148")
    assert Shiva::Warrior.walled?(walled_foe)

    not_walled_foe = foe("Behemothic Gorefrost Golem", id: 8)
    Shiva::Warrior.handle_line('You swing your sword at <a exist="8" noun="human">golem</a>.')
    Shiva::Warrior.handle_line("  AS: +630 vs DS: +700 with AvD: +30 + d100 roll: +52 = +158")
    refute Shiva::Warrior.walled?(not_walled_foe)
  end

  def test_walled_expires_after_30_seconds
    foe = foe("Grim Gigas Skald", id: 7)
    Shiva::Warrior.handle_line('You swing your sword at <a exist="7" noun="human">skald</a>.')
    Shiva::Warrior.handle_line("  AS: +630 vs DS: +760 with AvD: +30 + d100 roll: +52 = +148")
    Shiva::Warrior.instance_variable_get(:@last_rolls)["7"][:at] = Time.now - 31
    refute Shiva::Warrior.walled?(foe)
  end

  def capture_warrior_rolls_hook
    captured = nil
    load File.join(ROOT, "util/hook.rb") unless defined?(Shiva::Hook)
    orig = Shiva::Hook.method(:register)
    had_downstream = defined?(DownstreamHook)
    unless had_downstream
      Object.const_set(:DownstreamHook, Module.new)
      DownstreamHook.define_singleton_method(:list) { [] }
      DownstreamHook.define_singleton_method(:add) { |*| }
      DownstreamHook.define_singleton_method(:remove) { |*| }
    end
    Shiva::Hook.define_singleton_method(:register) { |name, &blk| captured = [name, blk] }
    begin
      load File.join(ROOT, "util/warrior.rb")
    ensure
      Shiva::Hook.define_singleton_method(:register, orig)
      Object.send(:remove_const, :DownstreamHook) unless had_downstream
    end
    captured
  end

  def test_roll_hook_tracks_real_xml_line
    captured = capture_warrior_rolls_hook
    assert_equal "warrior_rolls", captured[0]
    hook = captured[1]
    hook.call('You swing a zorchar katar at <pushBold/>an <a exist="225007094" noun="valravn">valravn</a>.')
    hook.call("  AS: +631 vs DS: +760 with AvD: +30 + d100 roll: +50 = -49")
    foe = foe("Eyeless Black Valravn", id: "225007094")
    assert Shiva::Warrior.walled?(foe)
  end

  def test_roll_hook_at_you_clears_pending_id
    captured = capture_warrior_rolls_hook
    hook = captured[1]
    hook.call('You swing a zorchar katar at <pushBold/>an <a exist="225007094" noun="valravn">valravn</a>.')
    hook.call('The valravn swings at you with its <a exist="225007094" noun="valravn">katar</a>.')
    hook.call("  AS: +631 vs DS: +760 with AvD: +30 + d100 roll: +50 = -49")
    foe = foe("Eyeless Black Valravn", id: "225007094")
    refute Shiva::Warrior.walled?(foe)
  end

  def test_best_foe_prefers_non_walled
    walled_foe = foe("Behemothic Gorefrost Golem", id: 7)
    free_foe = foe("Grim Gigas Skald", id: 8)
    Shiva::Warrior.handle_line('You swing your sword at <a exist="7" noun="human">golem</a>.')
    Shiva::Warrior.handle_line("  AS: +630 vs DS: +760 with AvD: +30 + d100 roll: +52 = +148")
    assert_equal free_foe, Shiva::Warrior.best_foe([walled_foe, free_foe])
  end

  def test_feint_priority_one_when_walled
    walled_foe = foe("Grim Gigas Skald", id: 7)
    Shiva::Warrior.handle_line('You swing your sword at <a exist="7" noun="human">skald</a>.')
    Shiva::Warrior.handle_line("  AS: +630 vs DS: +760 with AvD: +30 + d100 roll: +52 = +148")
    env = FakeEnv.new(name: :main, foes: [walled_foe])
    assert_equal 1, Shiva::Feint.new(env).priority(walled_foe)

    free_foe = foe("Behemothic Gorefrost Golem", id: 8)
    assert_equal 4, Shiva::Feint.new(env).priority(free_foe)
  end

  def test_kill_unavailable_for_walled_foe_with_free_foe
    walled_foe = foe("Grim Gigas Skald", id: 7)
    free_foe = foe("Behemothic Gorefrost Golem", id: 8)
    Shiva::Warrior.handle_line('You swing your sword at <a exist="7" noun="human">skald</a>.')
    Shiva::Warrior.handle_line("  AS: +630 vs DS: +760 with AvD: +30 + d100 roll: +52 = +148")
    env = FakeEnv.new(name: :main, foes: [walled_foe, free_foe])
    Tactic.set(:edged?, true)
    lich = Module.new
    claim = Module.new
    claim.define_singleton_method(:mine?) { true }
    lich.const_set(:Claim, claim)
    Object.const_set(:Lich, lich)
    kill = Shiva::Kill.new(env)
    refute kill.available?(walled_foe)
    assert kill.available?(free_foe)
  ensure
    Object.send(:remove_const, :Lich) if defined?(::Lich)
  end

  def test_pack_inert_when_disabled
    Shiva::Config.warrior_override = { enabled: false }
    golem = foe("Behemothic Gorefrost Golem")
    env = FakeEnv.new(name: :main, foes: [golem])
    Char.stamina = 100
    assert Shiva::Warrior.enabled? == false
    refute Shiva::WarriorBellowAll.new(env).available?(golem)
    refute Shiva::WarriorGrowl.new(env).available?(golem)
    refute Shiva::WarriorWarcryYowlp.new(env).available?(golem)
    refute Shiva::WarriorFury.new(env).available?(golem)
    refute Shiva::WarriorDisarm.new(env).available?(golem)
    refute Shiva::WarriorShieldTrample.new(env).available?(golem)
  end
end
