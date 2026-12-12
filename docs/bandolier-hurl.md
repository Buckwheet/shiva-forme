# Hurling with a bandolier and two weapons (bandohurl), notes for the shiva conversion

Source: `C:\Lich5\scripts\bandohurl.lic` (owner's script) plus Vaikar's log of 2026-12-12 14:15-15:05 (212 hurls).
Purpose: let a shiva action replace `script bandohurl(once)` in Vaikar's hunting_commands without losing behaviour.

## What the game does

| Step | Command | Game reply | Cost |
|---|---|---|---|
| Draw one weapon | `rub my loop` (an unlimited phantom loop such as "an ebon leather belt loop") | `You pull a glowing white francisca gracefully from your loop.` | Small RT. One rub fills **one** hand. |
| Draw the second | `rub my loop` again, only if the left hand is empty and the right holds the thrown weapon | same line | Small RT |
| Stance | `stance offensive` | stance line | None if already offensive |
| Throw | `hurl #<id>` or `hurl #<id> <location>` | **One `hurl` throws both hands:** `With a quick flick of your wrist, you deftly send a glowing white francisca into flight.` then `You throw … at <target>!`, an AS/DS line, a hit or miss, and `Momentum carries … to land nearby.` That sequence appears **twice**, once per hand. | `Roundtime: 4 sec.` (17 of 31 sampled), sometimes 3. Often followed by `Roundtime changed to 1 second.` |
| Afterwards | Thrown franciscas land in the room or fly off. The loop makes new ones, so they are never picked up. | `The white francisca flies past … disappearing into the local environs.` | None |

Facts the action relies on:
- **Two throws per command.** Damage, crits and flares (Vaikar's tawny gloves flare lightning: `** Frayed forks of blue-white lightning leap from Vaikar's tawny leather gloves …`) come twice per `hurl`, each with its own AS/DS roll.
- **Aim location is optional:** head, neck, chest, abdomen, left/right arm, leg or eye, back.
- **Shields intercept:** `The gigas shield-maiden skillfully interposes her targe…`, `…throws herself between Vaikar and the shield-maiden to intercept…`. Those are misses, not errors.
- **A dead or wrong target is refused:** `<creature> is already dead.` / `A little bit late for that don't you think?`. No throw happens. **Mark the id dead and pick another target.**

## Why bandohurl hit dead targets
The target is chosen first. Then come up to two `rub my loop` commands, each with round time, and a stance change. Only after that is `hurl #id` sent, and nothing checks the target again in between. In a busy room the target is often dead by then. Fix (deadtgt slice 2): check the target again immediately before `hurl`, and add refused ids to `$buckhunter_dead_ids`.

## Known telemetry bug
`C:\Lich5\logs\GSIV-Vaikar\bandohurl.jsonl` records `hits: 0`, empty `rolls` and `roundtime: 0.0` on every line, even for hurls that hit. Its DownstreamHook capture doesn't match the lines as they arrive; they probably carry XML tags or arrive after `fput` returns. CombatReview gets these numbers from the logs instead, so this file can't be trusted until it's fixed.

## Shiva action design (for the conversion)
- **Class:** `Shiva::BandolierHurl`, one action that does the whole sequence. Conditions:
  - `available?` when the character has the loop (`GameObj.inv` noun `loop`, or the configured noun)
  - Brawling or thrown-weapons training
  - the foe is alive and not marked dead
  - not stunned or webbed
- **apply(foe):**
  1. Rub until both hands hold thrown weapons; at most two rubs, skipping full hands.
  2. Set stance offensive if needed.
  3. **Check the foe again** (alive, in room, not in `$buckhunter_dead_ids`); if it isn't, return so the next step picks a new one.
  4. Send `hurl #id [aim]`.
  5. On `already dead` or `little bit late`, mark the id dead.
  6. Leave the hands as they are; the next hurl reuses whatever is still held.
- **Priority:** Vaikar opens with it and then uses unarmed combat (UAC). Rank it above punch while both hands are empty or holding thrown weapons. Keep aim location as a config setting (`[combat.bandolier] noun = "loop"`, `aim = ""`).
- **Two-weapon combat:** the second hand is filled only when the first holds a thrown weapon, so a hurl always throws two, never a thrown weapon plus a melee weapon. If the character carries a real off-hand weapon, the action must not rub into that hand.
- **Logging:** use shiva_step.log as for any action. CombatReview counts the two throws and the flares from the XML log, and credits the flares by name thanks to the possessive rule in crload-fix.
