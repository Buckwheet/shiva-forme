# Olib, file by file

This document covers **Olib 2.0.0-rc.7** by Ondreian, upstream `github.com/ondreian/Olib`.

The copy described here is `C:\Lich5\scripts\Olib`, read 2026-12-11 against Lich 5.25.1 and Ruby 4.0.9. It has 55 files in `lib/` and 3,284 lines.

The gem is **not** installed. Scripts put `Olib/lib` on `$LOAD_PATH` themselves and then `require 'Olib'`.

## Who depends on it

| Script | Author | Olib names it uses |
|---|---|---|
| `shiva.lic` and `~/gemstone/shiva` | Ondreian (forked as shiva-forme) | Most of it. See `docs/olib-fitgap.md`. |
| `eforage.lic` (293 lines) | Ondreian | `Bounty`(5) `Opts`(4) `Ok`/`Err`(6) `Containers`(2) `Char.right`(2) |
| `boxes.lic` (206) | — | `Area`(10) `Containers`/`Container`(6) `Inventory`(2) `Char.right/left`(3) `Loot`(1) |
| `give.lic` (99) | — | `Containers`(3) `Log`(1) `Char.right`(1) |
| `autoaccept.lic` (125) | Ondreian | `Containers`(1) `Char.right`(1) |
| `debug_eforage`, `debug_opts`, `debug_shiva_config`, `fix_shiva_config` | local helpers | Only load Olib. |
| `buckhunter.lic` | ours | None. It only pins itself to Lich's `Creature` against Olib (bh-35). |

**The ecosystem is Ondreian's script family:** shiva, eforage, autoaccept, and probably boxes and give. These scripts were written against Olib, and the Lich version they targeted predates the `Creature`, `Group` and `Bounty` classes Lich has now.

## Load behaviour (`lib/Olib.rb`, 10 lines)

The loader requires every file under `ext/` first, then `core/`, then all of `Olib/**`. Everything is loaded; there is no picking parts.

Load order matters for three files:
- `core/item.rb` is the base class for `objects/*`.
- `pattern_matching/*` defines `Ok`, `Err` and `Where`.
- `combat/creatures.rb` must load before `creature.rb`.

## Side effects on every script in the Lich session

These apply once any script requires Olib, because Ruby constants and core classes are global to the Lich process.

1. **Top-level classes that collide with Lich names:**
   - `Creature`: Lich has `Lich::Gemstone::Creature`, but scripts that say a bare `Creature` get Olib's. This caused the buckhunter crash on 2026-12-11.
   - `Stance` and `Bounty`: Lich has `Lich::Gemstone::Stance` and `Bounty`.
   - `Disk`: Lich has `Lich::Gemstone::Disk`.
   - `Log`, `Opts` and `Item`: Lich has `Lich::Common::Log` and `Lich::Util::Opts`.
   - Whether a bare name means Lich's or Olib's depends on the calling script's nesting and on load order.
2. **Reopens Lich's own `Lich::Common::Char`** (`character/char.rb`). It adds methods and overrides none of Lich's. Its two `hide` and two `unhide` definitions override each other, and the later ones win.
3. **Changes `MatchData#to_h` for all Ruby code** (`ext/matchdata.rb`):
   - Keys become symbols instead of strings.
   - Captures are stripped.
   - Numeric captures become Integers.
   - It crashes on a nil capture, because it calls `strip` on nil.

   Any script relying on Ruby's normal `m.to_h["name"]` breaks while Olib is loaded. **This is the most dangerous side effect.**
4. Adds `String#is_i?` and `#methodize`, `String#go2` and `Integer#go2`, `Symbol#to_game` / `ok?` / `err?`, and `Hash#to_struct`.
5. `include Result::Constructors` at top level (`pattern_matching.rb`) mixes Olib's `Ok`/`Err` constructors into `Object`, so every object gains them.
6. `group.rb` is **commented out** (`=begin MIGRATED TO LICH CORE`). Olib does **not** define `Group`; scripts get Lich's.

## Files

Each file has its line count, what it does, and notes on bugs and Lich overlap.

### Top level
| File | Lines | What it does | Notes / Lich overlap |
|---|---|---|---|
| `Olib.rb` | 10 | Loader (above). | |
| `version.rb` | 2 | `Olib::VERSION = "2.0.0-rc.7"`. | |
| `area.rb` | 55 | `Area`: everything on the room floor and in the room description, as Containers. `Area.deep` yields every item inside them, looking in or on when contents are unknown and descending one level into nested containers. Disks are skipped. | No Lich equivalent. Used by boxes.lic. |
| `bounty.rb` | 191 | `Bounty`: about 25 regexes over `checkbounty`. `Bounty.type` (`:cull`, `:gem`, `:get_heirloom`, `:report_to_guard`, `:none`, …), `task` (parsed captures), `type?` predicates via method_missing, `done?`, `cooldown?`/`cooldown!`. NPC actions: `find_npc`, `ask_for_bounty(expedite:)`, `herbalist`, `remove`, `find_guard`, `npc`. | Lich has `Lich::Gemstone::Bounty` (parser + Task) with **different type names** and no NPC actions. Used by shiva and eforage. |
| `go2.rb` | 65 | `Go2.room(target)` runs `;go2 <target> _disable_confirm_` unless you are already there; also `Go2.<tag>` for every map tag and `Go2.cost(room)` (silver cost of the path). Adds `"x".go2` / `123.go2`. | Wraps Lich's go2 script. Defining one method per map tag at load time is slow with big maps. |
| `log.rb` | 45 | `Log.out(msg, label:)` writes `[script.label] msg` as a debug preset (stdout when `--headless`) and prints exceptions with the first 6 backtrace frames; also `pp` and `dump`. | Lich 5.25's `Lich::Common::Log` is the same code upstreamed, with an on/off switch and a filter added. Olib's always prints. |
| `opts.rb` | 41 | `Opts`: parses `Script.current.vars`. `--flag` gives true, `--k=v`, `--k=a,b` gives a list, and a bare word gives true. Returns an OpenStruct; `Opts.x` and `Opts[:x]` work through method_missing (it re-parses on every call). `as_list(key)`. | Lich's `Lich::Util::Opts.parse(argv, schema)` needs a schema. Used by shiva and eforage. |
| `xml.rb` | 46 | `XML.tap { }` turns XML downstream on for the block; `XML.cmd(cmd, pattern:, timeout:)` sends and yields lines until timeout; `XML.lines`; `XML.match`. | Small helper; used by `Rill`. |
| `loot.rb` | 45 | `Loot`: an enumerable of `GameObj.loot` as Items (disks skipped), filterable with a block. | Used by boxes.lic. |
| `shops.rb` | 168 | `Shop.containers` / `items` (room containers and their contents) and `Shop::Container` (look at / in / on). `Playershop`: `balance` (`shop withdraw` probe), `items`, `where(props)`, `find_by_tags`, `sign`. | Player-shop browsing; uses `Olib.wrap_stream`. No users found. |

### character/
| File | Lines | What it does | Notes |
|---|---|---|---|
| `char.rb` | 171 | Reopens `Lich::Common::Char` and adds:<br>• hands: `left` / `right` return the held item as an Olib `Item`, or nil when empty<br>• `hide` / `unhide`<br>• `arm` (`gird`), `unarm` (`store both`), `swap`, `stand`, `aim(loc)` (remembers the last aim)<br>• `visible?`, `in_town?`<br>• bank: `withdraw`, `deposit_all`, `deposit`, `share`, and `wealth` (silver from a hidden `info` via DownstreamHook)<br>• `total_wound_severity` / `wounded?` (sum of Lich `Wounds` body-part values)<br>• `empty_hands { }` (stow both hands, run the block, take them back) | Bugs: `visible?` returns true when hiding (inverted). `wounded?` calls `.gt`, which Integer does not have. `share` uses `@silvers`, which is never set. Lich has none of these on `Char`. `Char.right`/`left` are used by shiva and all four other scripts. |
| `disk.rb` | 40 | `Disk.find_by_name(name)`, `Disk.all`: floating disks and coffins in the room, with the owner name; `to_container`. | Lich 5.25 has `Lich::Gemstone::Disk` (namespaced), so Olib's top-level `Disk` adds another collision for a bare `Disk`. |
| `group.rb` | 306 | **All commented out.** It was Group membership tracking through a DownstreamHook; it moved to Lich core. | Dead code. |
| `inventory.rb` | 20 | `Inventory.containers` (= `GameObj.containers`), `items`, `Inventory[name_or_id]`. | Used by boxes.lic. `items` calls `to_item`, which is not defined anywhere: a latent bug. |
| `mind.rb` | 61 | `Mind.state` / `percent`, and for each of 8 mind states: `Mind.<state>?`, `Mind.while_<state>`, `Mind.until_<state>`. | Lich has `checkmind` / `percentmind` / `checksaturated`. shiva uses `Mind.saturated?`. |
| `stance.rb` | 27 | `Stance.offensive` / `advance` / … waits out roundtime, then sends `stance X` unless already in it. | The `stance?` predicates reference an undefined `str`, so they always raise. Lich has `Lich::Gemstone::Stance.change`. |

### combat/
| File | Lines | What it does | Notes |
|---|---|---|---|
| `creature.rb` | 248 | `Creature < Exist`, the wrapper for one target:<br>• `status` as an array of symbols, `dead?` / `alive?` / `prone?` / `stunned?`, and `<archetype>?` / `<state>?` for undead, flying, webbed and the rest<br>• `tags` (type data plus name patterns: antimagic, lowly, trollish, aggressive-npc boss)<br>• `level` (from `creatures.json`, falling back to your own level)<br>• `injuries` (`look #id`, then parses about 42 wound phrases into a 0-3 per-limb map), `legged?`, `can_cast?`, `limbed?`, `kill_shot(order)` (first un-severed aim spot)<br>• `danger` (sum of state indexes; used for sorting)<br>• `target`, `targetable?`<br>• attacks: `kill`, `cast`, `fire`, `hurl`, `ambush`, `mstrike` (through `Attack.apply`)<br>• `search`, `skin` (return the items found) | Lich 5.25 has `Lich::Gemstone::Creature` (templates with level and family; instance status flags), a different API under the same short name. This is the collision behind the buckhunter crash. `injuries` sends a `look` to the game every call. |
| `creatures.rb` | 76 | `Creatures`: enumerable of `GameObj.targets` wrapped as `Creature`. Filters `Creatures.undead`, `.flying`, `.prone`, … (ARCHETYPES + STATES), `.bounty` (matches `Bounty.creature`), `.dead`. | Lich has `Creature.targets` / `in_room` (instances). |
| `metadata.rb` | 16 | `Creatures::Metadata`: loads `creatures.json` (30 KB: name → level and tags); `get(name)`, `put`, `repo`. | Lich's CreatureTemplate data is a newer source for levels. |
| `creatures.json` | — | Creature level table, generated by `scripts/fetch-creatures`. | Static; age unknown. |
| `attack.rb` | 56 | `Attack.apply(creature, verb, qstrike:)`: waits out roundtime, sends `verb #id` (or `qstrike N verb #id`), and captures the result through `Rill`. Parses AS/DS and CS/TD roll lines into `[:ok, resolution]` with a `likelihood` field; otherwise `[:err, reason]`. | No Lich equivalent. Bug: `likelihood` adds strings (the captures are not converted). |

### core/
| File | Lines | What it does | Notes |
|---|---|---|---|
| `exist.rb` | 86 | `Exist`, the base class for game things held by id. `Exist.fetch(id)` searches every GameObj list. `method_missing` forwards getters to the GameObj. `exists?` / `gone?`, `tags` (type + sellable), `effects` (status as symbols), `to_h`, `==` by id, `deconstruct_keys` (Ruby pattern matching). `Exist.scan(xml)` turns `<a exist>` links into Items. | Base of Item, Creature, Container, Scroll, Transaction, NPC. |
| `item.rb` | 69 | `Item < Exist`: `Item.of` (gives a Scroll for scrolls), `worn?`, `held?`, `take` (`get #id` until held; raises if both hands are full), `use { }`, `transaction` / `appraise` / `sell`, `stash` (back into the container it came from), `to_json`. | |
| `container.rb` | 60 | `Container < Exist`: on creation looks in it if the contents are unknown; `contents` (as Items), `closed?`, `each`, `where(**q)`, `find_by_tags`, `rummage`, `add(*items)` (`_drag #item #container` until it shows inside). | |
| `containers.rb` | 60 | `Containers.<name>` / `Containers[:name]` reads `Vars[name]` (for example `;vars set lootsack=backpack`), finds exactly one matching inventory item, and caches it as a Container. It raises when there are 0 or several matches. `right_hand`, `left_hand`, `registry`. | Depends on Lich `Vars`. Used by every Olib script. |
| `command.rb` | 13 | `Command.try_or_fail(command:, seconds:) { done? }` sends the command and waits until the block is true, returning `Err[...]` on timeout. `Command.lock { }` is a global mutex. | |
| `errors.rb` | 89 | `Errors::Mundane`, `TimedOut`, `Prempt` (flow-control exceptions used by `Olib.wrap*`), plus `Fatal`, `ContainerFull`, `InsufficientFunds`, `HandsFull`, `TooHeavy`, `DoesntExist` with help text. | They subclass `Exception`, not `StandardError`, so a plain `rescue` misses them. |
| `rummage.rb` | 41 | `Rummage`: `container.rummage.spell(n)` / `runestone` / `ingredient` / `holy` sends `rummage #id <mod> <q>` and returns `[ok?, line]`. | |
| `scroll.rb` | 36 | `Scroll < Exist`: `spells` (reads the scroll, parses `(num) name`), `knowledge?` (vibrant ink). | |
| `transaction.rb` | 88 | `Transaction`: `appraise` (shop appraise when in a gem shop, furrier or pawnshop, otherwise skilled appraise at Trading ≥ 25), `sell` (optional value threshold) returning `Ok[value:]` or `Err[...]`. Merchant-reply patterns built with `Rill`. | Its regexes include `Char.name`, fixed when the file loads. |
| `use.rb` | 35 | `Use`: `item.use { }`. `left`, `right` or `both` empties the hand(s), takes the item, runs the block, puts the item back, and refills the hands. | Calls `empty_left_hand` and similar from Lich's globals. |
| `utils.rb` | 122 | `Olib.do(cmd, re)` (= dothistimeout 5 s), `Olib.timeout(sec) { }` (thread-based), `turn_on_xml` / `off` / `xml?`, `wrap` / `wrap_greedy` / `wrap_stream` (send a command and feed each line to a block until `Errors::Mundane` or `Prempt` is raised, or 3 s pass), `Olib.exit`. | Thread-kill timeouts; `Dictionary.ignorable?` filters noise lines. |
| `verbs.rb` | 303 | `Verbs` mixin for items: `at`/`look`/`on`/`in`, `_inspect`, `tap`, `price`, `read`, `analyze`, `take`, `drop`, `sell`, `_drag`; one method each for open, close, analyze, inspect and weigh. | **Nothing includes it.** Dead code. |

### dictionary/, ext/, npcs/, objects/, pattern_matching/
| File | Lines | What it does | Notes |
|---|---|---|---|
| `dictionary/dictionary.rb` | 167 | `Dictionary`: tables of game-text regexes: heirloom, `tag` (`<a exist>`), `contents`, `ignorable?` (noise lines), `targetable`, older bounty patterns, gem appraise and sell patterns. | Partly superseded by `bounty.rb`. |
| `ext/hash.rb` | 6 | `Hash#to_struct`. | Global core-class change. |
| `ext/matchdata.rb` | 14 | `MatchData#to_struct`, and **overrides `MatchData#to_h`** (see side effect 3). | Global, and breaks Ruby semantics. |
| `ext/string.rb` | 9 | `String#is_i?`, `#methodize`. | Global. |
| `ext/symbol.rb` | 12 | `Symbol#to_game` (`:left_eye` → `"left eye"`), `#ok?`, `#err?`. | Global. Used by `kill_shot`. |
| `npcs/npc.rb` | 3 | `NPC < Exist` (empty). | |
| `npcs/npcs.rb` | 45 | `NPCS`: enumerable of non-aggressive `GameObj.npcs`. | |
| `objects/box.rb`, `clothing.rb`, `herb.rb`, `uncommon.rb`, `wand.rb` | 1-2 | Empty `Item` subclasses (type labels). | |
| `objects/jar.rb` | 100 | `Olib::Jar`: gem jar count, full/empty, `shake`, `fill`. | References `Gemstone_Regex`, `Library` and `Gem_O`, which are defined nowhere. **Broken / dead.** |
| `objects/jewel.rb` | 32 | `Jewel`: `appraise`, `normalized_name`, `sell`. | Uses `Dictionary.gems`, which is not defined in `dictionary.rb`. Likely broken. |
| `objects/jewelry.rb` | 9 | `Jewelry#heirloom?` (looks for initials). | `Regexp | Regexp` is invalid Ruby, so it raises when called. |
| `pattern_matching/result.rb` | 94 | `Result` (`Ok`/`Err` base): `Result[val]`, `===` shape matching (`case r when Ok[value: Any]`), `Any` wildcard, `Constructors`. | Uses `Fixnum` (removed in Ruby 3.2): raises on Array shapes under Ruby 4. Also has `Result:Constructors` (a typo for `::`) in `included`. |
| `pattern_matching/ok.rb`, `err.rb` | 3 | `Ok < Result`, `Err < Result`. | Used by eforage. |
| `pattern_matching/where.rb` | 3 | `Where < Result`; `&Where[noun: "x"]` works as a predicate. | Used by shiva (2 calls) and `Loot`/`Container#where`. |
| `pattern_matching/any.rb` | 0 | Empty. `Any` is defined in result.rb. | |
| `pattern_matching/outcome.rb` | 34 | `Outcome`: `{{var}}` templates turned into regexes. | Used by Rill. |
| `pattern_matching/rill.rb` | 50 | `Rill.new(start:, close:, timeout:)`. `capture(obj, "cmd \#{{id}}")` sends the command and collects the XML lines from the start pattern to the close pattern (prompt by default), returning `[code, match, lines]`. | Engine behind Attack, Search, Skin and Transaction. |
| `pattern_matching/pattern_matching.rb` | 4 | Requires the above and runs `include Result::Constructors` at top level (side effect 5). | |

### Non-lib files
`spec/` holds RSpec tests for bounty, creatures, mind, outcome and pattern matching. `scripts/` holds compile, fetch-creatures and release. Also present: `Olib.gemspec`, Travis/AppVeyor CI configs (stale), and `TODOS.md` ("Add documentation", "Better tagging for items").

## Summary for the "replace or keep" decision
- **What Olib really is:** a helper layer for Ondreian's script family. Several scripts besides shiva need it (eforage, autoaccept, boxes, give). Removing it from the scripts folder would break all of them, not only shiva.
- **The real risk is its global side effects, more than its age:** the top-level `Creature`/`Stance`/`Bounty`/`Log`/`Opts`/`Item` names and the `MatchData#to_h` override. These hit unrelated scripts, buckhunter included.
- **Dead or broken parts:** `group.rb` (commented out), `verbs.rb` (never included), `jar.rb`, `jewel.rb`, `jewelry.rb`, `inventory.items`, the `Stance` predicates, the `Fixnum` path in Result, `Char.visible?` / `wounded?` / `share`.
- **Options that fall short of removing it:**
  - (a) Leave Olib alone, and make our own scripts immune by fully qualifying Lich names (as bh-35 did).
  - (b) Fork Olib and namespace it under `Olib::`, with thin top-level aliases only where the family needs them.
  - (c) Per-script migration off Olib, shiva first (the fit-gap issues #21-#29).
