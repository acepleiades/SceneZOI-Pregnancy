# Development

For installation and player behavior, see the [README](../README.md).
For group scenes, see the [content pack guide and reaction playtest](group-scenes.md).
The checkpoints below preserve the evidence from individual builds. The
current rules and entry points are here at the top.

## Current implementation

SceneZOI Pregnancy subscribes to SceneZOI events from its B2 Stat binding.
For a different pregnancy mod, fork this repository or start with the
pieces that demonstrate the integration you need.

| To change | Start here |
| --- | --- |
| Which scenes and finishes count | [Observer.lua](../workspace/lua/B2/SceneZOIPregnancy/Observer.lua), [ContactPairs.lua](../workspace/lua/B2/SceneZOIPregnancy/ContactPairs.lua), and [SceneTrust.lua](../workspace/lua/B2/SceneZOIPregnancy/SceneTrust.lua) |
| Chance of conception, eligibility, and the native handoff | [AttemptQueue.lua](../workspace/lua/B2/SceneZOIPregnancy/AttemptQueue.lua) and [NativePregnancy.lua](../workspace/lua/B2/SceneZOIPregnancy/NativePregnancy.lua) |
| Protection decisions and the first-vaginal-entry review | [StagedProtection.lua](../workspace/lua/B2/SceneZOIPregnancy/StagedProtection.lua), [ManualProtection.lua](../workspace/lua/B2/SceneZOIPregnancy/ManualProtection.lua), and [NonCoitalProtection.lua](../workspace/lua/B2/SceneZOIPregnancy/NonCoitalProtection.lua) |
| Dialogue, task holds, and walkouts | [SessionSpeech.lua](../workspace/lua/B2/SceneZOIPregnancy/SessionSpeech.lua), [StoryDialogue.lua](../workspace/lua/B2/SceneZOIPregnancy/StoryDialogue.lua), and [StopReasons.lua](../workspace/lua/B2/SceneZOIPregnancy/StopReasons.lua) |
| First Aid Kit, save journal, and receipt recovery | [EmergencyKit.lua](../workspace/lua/B2/SceneZOIPregnancy/EmergencyKit.lua), [JournalLink.lua](../workspace/lua/B2/SceneZOIPregnancy/JournalLink.lua), and [journal-store.js](../workspace/ui/pregnancy_journal/journal-store.js) |

Barrier Protection owns the policy and appearance. Pregnancy interprets the
committed state and requests changes through a pair-scoped delegation.
HZoi Gameplay supplies encounter origin and stage intent and uses the same
SceneZOI speech queue for walk-in reactions.
[Barrier Protection policy declaration](https://github.com/acepleiades/SceneZOI-Barrier-Protection/blob/main/packs/barrier/external.json) ·
[HZoi Gameplay launcher](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/autonomous-scene-start.md) ·
[SceneZOI add-on API](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md)

### Automatic protection rules

Pregnancy 1.1.0 supports the AUTO rules introduced in SceneZOI 1.17.0
and Barrier Protection 1.3.0. Check `get_version` for
`features.participant_auto_rules == 1` and the session's
`barrier_protection.external` policy for `auto_rules == true`. The
`observer_features` report includes the host's `auto_rules` value.
With an older policy and `participant_policy_pair_default` support,
Pregnancy requests the previous pair-wide default. Without either
feature, it leaves the known pregnancy setting to the host.

[PregnancyProtection](../workspace/lua/B2/SceneZOIPregnancy/PregnancyProtection.lua)
waits for a visible native pregnancy and a playing session with Pregnancy
in the policy's delegates. It sets a priority 50 OFF rule for the session,
wearer, partner and `vaginal_sex`. A committed snapshot carrying the
`scenezoi.pregnancy.known` flag confirms the rule, even if a higher-priority
STI recommendation wins. Reserve that flag for Pregnancy. A successful
request alone does not confirm the change. Check
`known_pregnancy_protection_default` in the history.

#### Add a fertility rule

Register once with the `participant_auto_rules` capability or use an
existing `attachments` registration. Wait for a successful reply. The
example uses the `send` helper from [Barrier Protection's integration guide](https://github.com/acepleiades/SceneZOI-Barrier-Protection/blob/main/docs/auto-rules.md#connect-once).
Use a unique rule ID per concurrent effect. Here, `effect_id` is a short
identifier unique to this session and Zoi. The decimal ID string in
`participant_id` matches that Zoi in either role with any partner.

```lua
local args = {
    policy_id = "barrier_protection.external",
    rule_id = "species." .. effect_id,
    session_id = session_id,
    participant_id = zoi_id,
    actions = {"vaginal_sex"},
    priority = 50,
    mode = "off",
    flags = {"scenezoi.pregnancy.infertile"},
}
send("set_participant_auto_rule", args)
```

For a single directed pair, replace `participant_id` with `wearer_id`
and `partner_id`. For a temporary behavior that carries pregnancy risk,
omit the `flags` field. The switch and fertility are independent. SceneZOI
selects the highest priority, then the more specific rule, with ON winning
a remaining ON/OFF tie. The matching rules contribute their flags even
under a manual choice or an explicit agreement.

Session rules expire on exit. If the effect ends earlier, remove the rule
so SceneZOI can resolve the remaining recommendations. Losing the
integration also removes its rules. Reapply ongoing effects after
reconnecting.

```lua
send("remove_participant_auto_rule", {
    policy_id = args.policy_id,
    rule_id = args.rule_id,
})
```

#### Read the finish

Use the wearer's committed `row.on` from `task_completed`. Read the AUTO
recommendation separately from `row.auto_by_partner[partner_id].vaginal_sex`
when present. Its `flags` table is keyed by flag name. When a finish
qualifies for evaluation, follow its completion index from
`finish_observed` to `attempt_evaluated`.

| Evidence for this pair | Result |
| --- | --- |
| `flags["scenezoi.pregnancy.infertile"] == true` | `infertile_pair` takes precedence even with protection on or a manual choice. Pregnancy skips the discussion, draw and new First Aid Kit window. Existing exposures and inZOI's native family planning are unchanged. |
| Protection on | `protected` skips the draw. |
| Protection off under AUTO with a matching OFF recommendation, policy opt-in and nonempty `addon_id` and `rule_id` | `auto_rule_unprotected` records `auto_rule_owner` and `auto_rule_id`. A pending protection review still blocks the attempt. |
| Protection off under AUTO with a conflicting or incomplete vaginal rule entry | `unknown_protection` skips the draw. A missing entry leaves the existing unscoped candidate path available. |

A rule creates no player click or conversation receipt. For
`auto_rule_unprotected`, the SceneZOI picker and verified HZoi Gameplay
player invitations use player eligibility. An HZoi Gameplay NPC invitation
requires both Zois' native Autonomy and Allow Pregnancy, with permission
checked again after cleanup. Unverified starts stay observation-only.
An eligible finish uses the usual single draw and journal.

[Rule registration tests](../tests/pregnancy-protection.lua) ·
[Finish classifications](../tests/observer.lua) ·
[Origin and eligibility tests](../tests/attempt-queue.lua)

### Eligibility and First Aid Kit checks

Pregnancy uses three distinct checks. A conversation can succeed
even when the game rules out conception.

| Point in the encounter | Checks and diagnostics |
| --- | --- |
| Conversation | [ConversationProfiles.adults](../workspace/lua/B2/SceneZOIPregnancy/ConversationProfiles.lua) resolves two living Zois with `EB1BodyAgeType.Adult` and requires native `IsLovable` both ways. A failed lookup or pair check can produce `participants_unavailable` in `protection_opportunity`. |
| Finish, cleanup and handoff | [NativePregnancy](../workspace/lua/B2/SceneZOIPregnancy/NativePregnancy.lua) checks body age, the directed physical pair, mutual `IsLovable`, existing pregnancy, pending tests, household capacity, native `CanPregnancy` and applicable autonomy. For `eligibility_rejected`, inspect the nested eligibility status, e.g. `ineligible_body_age`, `not_lovable`, `household_full` or `native_disallowed`. |
| Kit availability and completion | [AttemptQueue](../workspace/lua/B2/SceneZOIPregnancy/AttemptQueue.lua) checks the save journal, the receiver's own current eligibility and the original 12-hour window. The kit does not need the other participant or another `CanPregnancy` call. |

[SettingsRelay](../workspace/lua/B1/SceneZOIPregnancy/SettingsRelay.lua)
looks for the interaction bag, marker buff and both patched selection sets.
If the runtime has never confirmed kit support when a finish occurs, the
fallback can resolve a passing draw at clean exit without opening a window.
For a missing kit option, check `kit_supported`, `journal_ready`,
`attempt_evaluated` and `exposure_opened` before debugging the furniture.

[EmergencyKit](../workspace/lua/B2/SceneZOIPregnancy/EmergencyKit.lua)
clears the tracked action when control changes and retries removing the
previous Zoi's marker if the entity or buff data was temporarily missing.
The interaction must finish under player control with the matching actor,
kit and queue. Check `kit_action_started`, `kit_action_finished` and
`exposures_treated`. The optional `dose_reaction` records a moodlet effect.
See [kit regressions](../tests/emergency-kit.lua) and
[native eligibility tests](../tests/native-pregnancy.lua).

## Investigate a missing protection prompt

Ask for this single file after the player reproduces the issue.

    Documents\inZOI\Mods\InGame\SceneZOIPregnancy_77FD0233\pregnancy_runtime\history.cfg

[Diagnostics](../workspace/lua/B2/SceneZOIPregnancy/Diagnostics.lua) formats
simulation events and sends them to the [client writer](../workspace/lua/B1/SceneZOIPregnancy/History.lua).
The rolling history keeps up to 512 rows or 128 KiB across loads. Writes
are batched. A transient read failure leaves the earlier history intact.
This file has no role in save recovery. It includes local entity IDs, scene
and relationship details and hidden outcomes. Ask for it privately.

1. Find the relevant `observer_ready` and `encounter_observed` records.
   Follow the `session_id` across stages and revisions. Check how the
   encounter started, the controlled Zoi, focus, plan, actions, entry
   autonomy, policy and clock. `journal_ready` matters for conception and
   the First Aid Kit. Conversations can run before the journal is ready.
2. Read each `protection_opportunity`. It records the actual pair and
   the first reason each check stopped for that node and beat. When the
   mod scores a proposal, compare each Zoi's motive scores, relevant traits,
   directed relationship value and partnership, mood flags, Parenting,
   excitement and random adjustment with the threshold. An unavailable
   answer route can prevent scoring altogether. The controlled participant
   is the only possible player responder.
3. `staged_protection_decision` separates an autonomous exchange from
   `player_reply_required`. On a focused autonomous exchange, follow
   `story_speech` and `exchange_finished`. On a player request, follow
   `protection_prompt_enqueued` (native submission), `protection_prompt_shown`
   (native current event), and `protection_prompt_ui` (the client usually
   sees `controls=4 answers=2`, including two clickable portraits).
   A quick reply can precede the sample. An unfamiliar widget layout
   may have visible controls without recognizable answer buttons.
   `protection_prompt_response` records the receipt. A decline can also
   be the game's default after the countdown. `staged_player_answer`
   confirms the session still accepted the response.
4. A current or queued native card takes priority. On `native_card_busy`,
   the staged scheduler keeps the exact pending offer and checks again at
   most once per second for up to 60 seconds. The same pair, beat, stage,
   host, focus, control, permissions and policy must still apply. A rejected
   submission with uncertain delivery is never replayed. Look for
   `protection_prompt_retried`, `protection_prompt_abandoned` or
   `protection_prompt_dismissed` and the associated reason.
5. Check `barrier_click`, `staged_protection_committed` and
   `staged_protection_active` before interpreting `finish_observed`.
   For a quiet encounter, check [the AUTO result](#read-the-finish)
   and look for `protection_already_off` or `infertile_pair` in
   `protection_opportunity`.
   Follow the completion index through eligibility, the draw, cleanup,
   any First Aid Kit action, dose and final handoff. Match the session ID
   with SceneZOI's `scene_history.cfg` if framework evidence is needed.

The `[SceneZOI Pregnancy]` lines in `%LOCALAPPDATA%/BlueClient/Saved/inzoi_lua.log`
remain a fallback for startup or transport failures. Neither the player's
save nor the `pregnancy_journal` relay files are needed for routine reports.

## First save and upgrades

When a save already contains a valid Pregnancy journal, inZOI restores it
as part of loading. For a save created without the journal, let the
household finish loading and use ordinary **Save** or **Save As**. This can
activate the journal in the loaded household without a reload, as soon as
the mod reads back the same UI view and its new save epoch. A Save As
creates a branch with its own copy of the journal.

The native load callback can also be absent after a journal UI remount.
The runtime needs a verified journal before it offers emergency
contraception or starts a pregnancy. If a developer reloads the UI app by
itself and sees `native_restore_required`, reload the desired game save to
restore the journal. Use `journal_ready` with `source=restored` or
`source=collected` to verify activation.
[Native journal store](../workspace/ui/pregnancy_journal/journal-store.js) ·
[B2 verification](../workspace/lua/B2/SceneZOIPregnancy/JournalLink.lua)

## Current finish rule

Pregnancy reads the completing male Zoi's `excitement` task and the
active directed `vaginal_sex` action from the same SceneZOI event.
A reported `orgasm` identifies the finish. The actor's committed barrier
state, encounter provenance and native eligibility determine whether an
exposure can be recorded. HZoi's standing, bed and sofa scenes use this
same rule. Earlier prototypes used a reviewed scene ID, then a fingerprint
or an internal-finish marker. Those requirements belonged to the builds
described in the historical checkpoints below.

An effective pair agreement uses the exact committed receipt for the
recipient to prove autonomous or player-approved authority. The Lua
regression tests exercise this path through the NPC invitation, cleanup,
the emergency contraception window and handoff. The legacy action-scoped
receipt remains supported. The lower-priority default for a discovered
pregnancy carries no decision authority.

The [known pregnancy rule](#automatic-protection-rules) can register
during a playing lead-in. It targets only vaginal sex on hosts and
policies with AUTO rule support. The hidden native test stage keeps
the player's usual policy and dialogue. Once the pregnancy is known,
automatic requests stop. A direct button press can still draw a reaction
about protection.

A manual OFF click during a protected non-vaginal action applies to the
current pair's non-vaginal activities. Pregnancy also recognizes the scoped
click in an explicit lead-in with one unambiguous partner. If AUTO restores
protection at first vaginal entry, the partner can react or answer a
native choice card with protection on. A confirmed answer applies to that
pair. The review works with automatic stages and manual navigation.

With AUTO rule support, Pregnancy drops the review when the pregnancy
is known, the pair has the infertility flag, or AUTO already leaves
vaginal protection off. An earlier click cannot authorize a new finish in
these cases. A staged lead-in also skips an offer if the vaginal rule
already predicts OFF. If an offer becomes obsolete, the mod can cancel
speech, close the prompt and release the task hold. A late answer cannot
create an agreement.
[Lead-in and partner-switch tests](../tests/non-coital-protection.lua) ·
[Staged prompt tests](../tests/staged-protection.lua)

With a framework that supports `participant_policy_player_scope`, the
Barrier button uses the currently resolved wearer and partner. A direct OFF
click in a vaginal scene carries for that pair. The same button for a
different partner keeps both pairs' decisions separate. Turning AUTO back
on clears the active pair's explicit choice and restores its normal policy.
A shared wearer with ambiguous contacts stays under the existing policy.

### Earlier playtests with pair defaults

In Pregnancy playtest 2, the installed build showed OFF with AUTO on
through oral and vaginal activities after a confirmed native pregnancy.
Manual ON survived navigation. Switching AUTO back on restored OFF.

The ModKit Lua suite passed with this rule. An offline check replayed
male excitement completions from all eight current HZoi vaginal loops.
The original scene declarations classified as `unprotected_candidate`
with protection OFF and `protected` with it ON. Replays of a completion
were counted once. The earlier retail checkpoints cover the native
pregnancy handoff.

In **Pregnancy playtest 2**, the packaged fix ran **Bed Mounted Sex and
Kissing** on a queen bed and **Sofa Rear** on a stock sofa. With Barrier
Protection ON, each completion was classified as protected and generated
no roll. With protection OFF, normal rolls passed on the first bed
attempt and the sixth sofa attempt. In both cases the test advanced the
game clock past the emergency contraception window after clean Exit.
inZOI reported Minah Koo in its hidden `PregnancyTest` state, with the
native test ready and Jaewoo Kwon as the genetic parent. The original
save was used for both tests, with changes discarded between them.

## First checkpoint

The initial B2 add-on subscribed to SceneZOI's public completion events for all
sessions. It followed the directed coital action, read committed
protection from the completing actor's row in the original event, and
wrote `finish_observed` to the inZOI Lua log. The result categories are
`protected`, `unprotected_candidate`, `unknown_protection`, and
`unreviewed_finish`. The in-memory completion index prevented repeat
observations during the Lua run. Later checkpoints added candidate
evaluation and a journal-guarded native handoff.

The reviewed case at that checkpoint was HZoi 1.5.1's Standing Rear Sex loop
(`hzoi.standing_rear`), with SceneZOI 1.8.6 and Barrier Protection 1.0.0.
The reviewed scene declaration, serialized with recursive key sorting,
UTF-8 and no optional JSON whitespace, has SHA-256
`c4e95a88d4895f2b5577793c9ef0476dfa33eaeb23c9aa18942ac76f026d5b3e`.
The public API at that checkpoint supplied the scene ID and event shape.
A later prototype used the scene identity API to compare the deployed
declaration against the reviewed one.

## Offline tests

Run from the repository root with the installed ModKit's Lua DLL.

```powershell
python tests/run.py --modkit-root "S:/Epic Games/inZOIModKit"
node tests/journal-store.cjs
node tests/journal-view.cjs
```

`workspace/lua/B2/SceneZOIAddon/` includes the public SceneZOI SDK. Compare
it with the framework version targeted for the release. Use the
[current release combination](../README.md#install-and-play) for testing.
[Upstream SceneZOI SDK](https://github.com/acepleiades/SceneZOI/tree/main/sdk)

`SessionSpeech.lua` negotiates the shared queue and waits for its ticket.
A visible exchange holds the active excitement tasks. An autonomous
agreement keeps its hold through the scoped policy acknowledgement. A
manual choice or refusal normally releases the hold when the exchange ends.

After editing speech in `RuntimeText_SpeechBubble.json`, run
`python tools/sync_speech_timing.py`. It updates the Lua reading times and
the native bubble lifetimes. The test runner checks that both match the
shipped text. Short lines get about 3.67 real seconds. Longer lines get more
time according to their word and character counts. There is a 0.325-second
gap between speakers. The final
reply keeps its full reading time before an autonomous decision takes effect.

## Package the Windows release

Use a registered ModKit project named `SceneZOIPregnancy_77FD0233` and
a fresh export directory. The release uses the assetless PackageUGC path.

| Repository source | Location in the ModKit project |
| --- | --- |
| [Plugin descriptor and author manifest](../modkit/SceneZOIPregnancy_77FD0233) | Project root and `Meta/mod_manifest.json` |
| [Lua sources](../workspace/lua) and [data inventory](../workspace/data_files.json) | `workspace/lua/` and `workspace/data_files.json` |
| [Journal UI](../workspace/ui) | `ui/` at the project root |
| [JSON patches and translations](../workspace/Content) | `Content/JsonPatch/` and `Content/StringTableExport/` |

The data inventory's empty `files` list is expected. Copy all the native
patches and string tables from `workspace/Content/`. Use ModKit's
`pre_share_plugin` preparation and compare the prepared `lua/` tree
with the staged Lua files before packaging. Follow the
[SceneZOI packaging walkthrough](https://github.com/acepleiades/SceneZOI/blob/main/docs/first-gameplay-addon.md).

Verify the exported ZIP before installing it.

- The single top-level folder contains `mod_manifest.json`, the
  `.uplugin`, protected `lua/`, `ui/pregnancy_journal/` and both
  native data directories under `non_ufs/`. Compare those native files
  with their staged sources.
- The packaged `Dependencies` must include `SceneZOI_93C44199`,
  `SceneZOIBarrierProtection_3548FC0E` and `HZoi_660649D8`. Verify these
  even when the author manifest declares all three. Pregnancy ships no
  cooked assets, maps or game containers.
- Include [LICENSE](../LICENSE) as `LICENSE.txt` and identify the release
  and matching source commit in `SOURCE.txt`.

## Prepare the first retail test

These steps reproduce the first observer checkpoint with its original
assets and save. For the release, use the [Windows packaging guide](#package-the-windows-release)
and the [current finish rule](#current-finish-rule).

1. Create an empty ModKit project for SceneZOI Pregnancy and copy
   `workspace/lua/` and `workspace/ui/` into the corresponding Lua and UI
   folders. The journal relay targets the project ID
   `SceneZOIPregnancy_77FD0233`. In `Meta/mod_manifest.json` declare dependencies
   `SceneZOI_93C44199`, `SceneZOIBarrierProtection_3548FC0E` and `HZoi_660649D8`.
2. Copy `workspace/Content/JsonPatch/Buff_patch.json` and
   `workspace/Content/StringTableExport/RuntimeText_Buff.json` into the
   project's matching Content subfolders. The native export supplies
   the moodlet's English text. Use ModKit's assetless PackageUGC path to
   prepare protected Lua, the encoded UI manifest, and both native JSON
   files. Check that the two data files are under `non_ufs` and that the
   dependency IDs are present in the packaged manifest. The observer
   uses a B2 Stat binding. The journal also needs the B1 appearance binding
   and the always-on transparent UI app.
3. Load **Pregnancy dev - After deaths**. Keep **Pregnancy dev - Before
   deaths** as the recovery save. Confirm `observer_ready` in
   `%LOCALAPPDATA%/BlueClient/Saved/inzoi_lua.log` after loading.
4. Run the reviewed loop once with protection ON and once OFF. Expect
   `protected` and `unprotected_candidate` respectively. Confirm a
   non-coital finish produces no observation and a coital scene without a
   reviewed finish produces `unreviewed_finish`. Check that turning
   protection on with a mismatched attachment still gives `protected`
   if the committed row is ON. Switch control during another session to
   check subscription ownership. Stop with an ordinary SceneZOI Exit.

[SceneZOI add-on packaging walkthrough](https://github.com/acepleiades/SceneZOI/blob/v1.8.6/docs/first-gameplay-addon.md)

### Retail result

The native `SceneZOIPregnancy_77FD0233` package loaded in retail inZOI.
In **Pregnancy dev - After deaths**, Standing Rear Sex recorded `protected`
for completion 1 with the barrier ON and `unprotected_candidate` for
completion 2 after the barrier was switched OFF. Bed Mounted Sex and
Kissing recorded `unreviewed_finish`. SceneZOI completed cleanup for both
sessions. The receiving Zoi's pregnancy state, save checksum, and original
autosave setting matched their starting values.

## Native handoff checkpoint

The `NativePregnancy` helper checks the actual source and receiver's age,
physical sex, current pregnancy, pending test buffs, household capacity,
and the native `CanPregnancy` condition. The tested player-directed route
calls native `Prepare` with the genetic partner and applies the stock
`PregnancyTest_Success` buff. inZOI uses that buff to start the pregnancy
and offer the regular toilet test. An uncertain native write blocks a
second attempt for that receiver in the current Lua run.

In a disposable branch of **Pregnancy dev - After deaths**, the probe
rejected the reversed pair, verified the hidden `PregnancyTest` stage
and the intended genetic parent, then ran the native toilet test. inZOI
showed its pregnancy notification and advanced to `PregnancyEarly`.
After saving and reloading the QA result, the receiver was still in
`PregnancyEarly` with the same genetic parent.

A synthetic `Autonomy` context returned `true` for the played household
in this build even though the documented interaction condition can reject
that case. The helper records the native result and effective settings for
diagnostics. The writer was restricted to player-directed starts at this
checkpoint. See [Staged autonomous conception](#staged-autonomous-conception)
for the later retail checks.
[Native pregnancy condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/) ·
[Native pregnancy execution](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-pregnancy/)

## Scene cleanup checkpoint

At this checkpoint an eligible, reviewed finish with committed protection
OFF received one draw. The threshold is 10% per eligible finish. A winning
attempt waits for a later `session_ended` from the same SceneZOI host and
session. It requires successful framework cleanup and rechecks native
eligibility before handing off. Saving, aborted cleanup,
unverified launch sources, and replayed completions block the handoff.
At this checkpoint, the development add-on ran in dry-run mode and logged
`would_start` without calling the native writer.

In retail, a temporary test add-on used the same queue and native checks
on a disposable copy of **Pregnancy dev - After deaths**. With protection
ON, the Standing Rear Sex finish never reached the queue. After switching
protection OFF, a forced draw of `0.01` queued one attempt and the receiver
remained unpregnant until Exit. SceneZOI reported both Zois restored. The
native call then created exactly one hidden `PregnancyTest`, ready for the
stock toilet interaction, with the expected genetic parent. The original
save checksum was unchanged.

Dry-run mode remains the default while save-scoped idempotency and scene
and encounter origin checks are still being verified.

## Save journal checkpoint

The attempt queue records the completion identity, its event index,
the draw when one was made, and the result. A live attempt must
claim its journal entry before calling the handoff. Restored entries are
receipts. Even a recorded winning draw awaiting cleanup has no permission
to start a pregnancy after reload. The Lua and UI storage layers share a
versioned format and reject corrupt records. The prototype caps the
journal at 128 entries. At capacity a new attempt can replace the oldest
settled receipt from a different host. Same-host, pending, claimed and
uncertain records retain their slots. When there is no safe slot, the
runtime records `journal_full` and skips the draw.

On retail build `20261203.17797.W-362582`, a transparent test app used
`inzoi.saveState` to write separate markers to two disposable Save As
branches. In one game process, reloading B, A, an older save, and B again
returned beta, alpha, a fresh app with no load callback, and beta. The
Stat binding logged twelve `on_savegame` calls across the two saves and
no `on_loadgame` calls across reloads. The UI layer has a confirmed
native readback path. Its store stays unavailable until it receives a
valid native snapshot or the caller independently confirms an empty
save.

In a separate disposable save, the UI store wrote a pending record and a
settled record with draws of `0.01` and `0.02`. The game restored the exact
records to a fresh view. A temporary B2 probe restored that snapshot into
the attempt queue and replayed both completion identities and a clean
Exit. It recorded zero eligibility checks, zero new draws and zero native
handoffs. The receiver remained unpregnant and the development save's
checksum matched its starting value.

The dry-run runtime at this checkpoint used an in-memory journal. The
save callback may run after simulation state has already been serialized.
[ModKit UI app lifecycle](https://mod-docs.playinzoi.com/docs/modkit-docs/modkit/project/uimod/03-workspace/)

## Live journal checkpoint

The B2 attempt queue exchanges versioned snapshots with the native
SaveState app through a B1 relay. The mailbox carries requests and
acknowledgements. Loading a save takes its snapshot from the native app
callback. A reply timeout holds local receipts while the relay verifies
its view and revision, including during a pause. A fresh native load
invalidates the earlier view and stops its restored receipts from
reopening live work.

An older save can supply no native callback. A new, stable view reports
such a journal as provisional for dry-run use. Reloading just the app can
also produce no callback. Reload the save to restore its journal when
developing with a hot-mounted app. A production native writer still needs
positive save provenance and a save/cleanup ordering check.

The retail test on a disposable copy of **Pregnancy dev - After deaths**
used the reviewed HZoi finish with protection OFF and a forced draw of
`0.01`. Normal Exit restored both Zois and cached `would_start`. Saving
and reloading restored that record with the same draw. A second attempt
was saved while it still awaited cleanup. SceneZOI restored the Zois with
`stop_reason=saving` and the live attempt was rejected. That file
contained the earlier `pending_cleanup` receipt. Its reload produced
zero further evaluations or handoffs. Native pregnancy state remained
unchanged through both dry-run scenarios.

The relay completed two new exchanges with the game paused. The original
development save opened with a provisional empty journal after the QA
save had three entries. Its checksum matched the starting value.

## Save and Exit overlap checkpoint

In the writer test, a successful SceneZOI Exit changes a passing entry
to `handoff_claimed`. The B2 runtime waits for acknowledgement from the
current native-loaded journal and its current save epoch. After the
acknowledgement it rechecks eligibility and calls the native writer once.
During a native save, the B2 Stat callback interrupts live attempts and
the UI provider advances the save epoch when the game collects its
snapshot. An acknowledgement from an earlier epoch cannot start a
pregnancy. Loading a saved claim preserves it as an inert receipt.

If the UI view restarts without receiving a native snapshot, it can
report a provisional journal. The relay keeps any journal already held
by the live runtime and waits for native restore. A retail UI-only
remount reported `native_restore_required`. Reload the save after a full
hot remount when testing. The runtime at this checkpoint used dry-run mode.
Enabling conception also requires verified scene and encounter provenance.

A disposable copy of the development save was first saved and reloaded
to establish its native journal. The test used the reviewed HZoi finish
with protection OFF and a forced draw of `0.01`. For the overlap case,
the test adapter held the claim response after the UI cached the claim.
Native Save ran before that response, while SceneZOI had reported a
successful normal Exit. The attempt settled as `save_interrupted`, with
zero native calls. Reload restored the earlier `handoff_claimed` receipt
and the receiver stayed unpregnant.

The second case let the ordinary claim response arrive. The cache
acknowledgement preceded the single native call. The hidden
`PregnancyTest` had the expected genetic parent, and saving and
reloading restored the `started` receipt and the native test stage.
The original development save's checksum was unchanged.

## Scene identity and launch source

At this checkpoint, the observer required the active node's
`scene_identity` to match the reviewed owner and declaration fingerprint
before it classified a finish as eligible for a roll. The reviewed HZoi 1.5.1 Standing Rear Sex
loop loads as `hzoi` and `fnv1a64:f4c5b6159b98f2e0`. Its canonical
SHA-256 agreed with the installed `Text_UI` patch. The host fingerprint
covers the scene declaration and its asset references. A reviewed
declaration is one part of validating the installed pack and assets.

HZoi 1.5.1 has seven other loops with a vaginal action. The sofa rear
loop and the queen and single variants of the mounted, missionary and
spooning loops had no authored internal-finish marker and were outside
that checkpoint's allow-list. In retail, Standing Rear Sex observed the expected directed
finish with protection ON and OFF. Queen Bed Mounted Sex and Kissing
reported a separate fingerprint and an unreviewed finish.

The host reported `manual_picker` for the foreground picker path.
Queuing HZoi Gameplay's native Romance invitation for the same pair
recorded acceptance and arrival at the venue. Its actual session had
owner `hzoi.gameplay`, source `addon`, operation
`start_autonomous_scene`, and the host's planned and background flags.
The producer shares this operation for player and NPC invitations. HZoi
Gameplay now attaches the original inviter and invitation source to that
request. Pregnancy checks the annotation against the host-owned session
metadata before classifying the launch as `hzoi_player` or `hzoi_npc`.
Unknown versions, missing evidence, and mismatched initiators keep the
generic `addon` classification. Current focus and playback Auto are
independent of the recorded origin.

The queue at this checkpoint could evaluate a reviewed finish from a
verified player invitation after ordinary framework cleanup. NPC
invitation starts were observation-only for conception while the native
autonomous pregnancy context was being verified.

In retail, a native Romance invitation completed the acceptance and
venue arrival path. Pregnancy logged `hzoi_player` at SceneZOI session
start and kept that origin as the plan changed stages. The protection
question appeared in the coital stage. That particular HZoi scene's
finish was outside that build's reviewed conception set. The NPC launch annotation
and the comparison against the host were exercised in Lua fixtures.

## First protection conversation

This historical prototype used a panel that was removed. See
[Native protection dialogue and memories](#native-protection-dialogue-and-memories)
for the current input and presentation.

The panel appears beside a ready, foreground manual or verified
HZoi Gameplay scene when the two adult participants have one directed
coital action and committed protection is ON. Either participant can ask when controlled. The
partner's own native traits, relationship, mood and excitement shape
the response. A hesitation opens a later approach only after a change
in intensity and a gap of four seconds of active playback. The model
allows up to three approaches and closes on refusal or agreement.

In retail, each member of the same pair asked while controlled and the
other answered from their own profile. An agreement leaves protection ON
and offers a separate **Remove protection** confirmation when the
installed Barrier Protection declaration delegates that action. With older
dependencies the agreement points the player to the existing Barrier
Protection switch.

Confirmation checks the current scene, wearer, possession and committed
policy revision. The panel reports success only after SceneZOI publishes
the exact request as a committed change. Navigating away, switching control,
or changing Barrier Protection directly clears the earlier confirmation.
The log records the player decision and encounter origin separately.
Automatic protection decisions and native speech remain follow-up work.

In the same retail build, an agreement on Standing Rear Sex kept
protection ON. Confirmation switched the wearer's committed state OFF,
and the native finish reached `would_start` after normal Exit. In a
second session, turning AUTO off between agreement and confirmation
retired the old button ticket. Replaying that ticket left protection ON.
The test left the receiver unpregnant and the original save checksum
matched its starting value.

## First playable handoff and conversation outcomes

The normal Stat binding enabled the native pregnancy writer for verified
player starts at this checkpoint. An existing save without a Pregnancy
journal first opens in provisional mode. The original build needed a save
and reload before `journal_ready` reported `source=restored`. The First
Aid Kit section describes how the current build also accepts a save in a
known live view. A provisional journal can record attempts. The normal
roll remains 10% per eligible finish.

In retail build `20261208.17895.W-364526`, a disposable Save As copy was
saved and reloaded with an empty journal. The test used the real protection
question and confirmation, the reviewed Standing Rear Sex finish and a
fixed draw of 0.01. The receiver stayed unpregnant until normal Exit.
The current journal acknowledged one claim and the native game created
one hidden `PregnancyTest` with the intended genetic parent. Reload kept
that parent, the test state and the settled receipt without another
write. Taking the normal toilet test advanced to `PregnancyEarly`.

A firm refusal ends further requests for the encounter. When the partner
voiced a concern the player can reassure them while leaving protection on.
A significant shared refusal requests `Romance -2`. An accepted
reassurance requests `Romance +2` and supersedes any earlier sting.
The game applies its own scaling and limits in each direction. A hesitant
agreement that actually switched protection off can give the responder
**Second Thoughts** after ten in-game minutes following clean Exit, even
when no finish occurred. This prototype keeps reconsideration in the
current play session. Saving or reloading before it settles discards it.
[Native relationship command](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addrelationship/) ·
[Native buffs](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2buffcomponent/)

The retail consequence test supplied fixed profiles to reach three
outcomes on demand. A confirmed removal followed by clean Exit before
any finish gave only the respondent the native **Second Thoughts**
moodlet after the clock advanced. A refusal kept protection on and
lowered both Romance values. A second refusal followed by accepted
reassurance kept protection on and raised both values. That first test
used a runtime Buff patch.

## Packaged gameplay and wearer compatibility

On a fresh retail launch, the native package connected the B2 observer
and the journal view. The game loaded the **Second Thoughts** Buff row
and both English strings from the packaged native string export.
Standing Rear Sex offered the protection question and committed the
confirmed switch. In a second run, the receiver was set to Worried after
Exit to exercise the delayed branch. **Second Thoughts** appeared in
their native buff component after advancing the game clock by eleven
minutes. The encounter ended before any finish.

For the skeleton test, the Barrier Protection variant was pointed at a
mesh with a different skeleton. SceneZOI kept the original HZoi
attachment and reported `skeleton_mismatch`. With the wearer's policy
ON, Pregnancy classified the reviewed finish as protected and skipped
the roll. Switching that same wearer's policy OFF made the next finish a
candidate while the original mesh stayed in place.

A three-Zoi stand-in with two adult wearers exposed two independent
Barrier Protection controls. Turning one wearer OFF left the other ON.
Pregnancy's conversation still requires a pair while protection is
committed per wearer for the session. Offline completion fixtures
verified independent wearers, rejected ambiguous recipients and replayed
events, and allowed at most one native handoff for the same receiver per
encounter. The live tests discarded all gameplay state on Exit to Lobby
and verified the development save's original checksum.

## Staged protection decisions

This checkpoint used the original settings overlay. See
[the current native autonomy rules](#native-protection-dialogue-and-memories).

At this checkpoint, **Ctrl+Alt+P** and the `pregnancy.settings` console
command opened the **Off**, **NPC Only**, and **Full** selector. It defaulted
to Off. After the player chose Apply, the mod saved the preference with the
installation. A missing or stale read fell back to Off.

The autonomous path consumes HZoi Gameplay's versioned stage intention
for the original two adult participants. It can record an agreement in
stage 2 while the wearer's automatic policy is already OFF, then scope the
change to that pair's vaginal action on a subsequent stage. When the
lead-in is unavailable it evaluates the first eligible coital loop or a
later beat. It validates the actual action's roles on entry. Scope stays
dormant for other activities and the wearer can take over with the
existing Barrier Protection controls.

The normal SceneZOI scene lease temporarily disables native autonomy to
keep Zois from interrupting playback. Autonomous decisions therefore
use SceneZOI's pre-lease autonomy reading, together with current native
Allow Pregnancy settings and the global autonomy gate. At this checkpoint,
NPC Only offered separate agree and keep-protection actions to the player.
Full could also decide for the controlled Zoi when the native gates allowed it.
An explicit manual protection choice can supersede the scoped decision.
Repeated approaches follow the existing hesitation limits and a firm
no closes the conversation. Scope is supported by
`features.participant_policy_action_scope`.

The protection decision, player answer or autonomous answer, and encounter
origin are recorded independently. A qualifying finish with an active
scoped OFF decision is logged as `autonomous_unprotected`.

Retail checks used the existing development save with autosave disabled
and fixture personality scores to make the decision repeatable. A
spontaneous HZoi NPC invitation in Full recorded an agreement in stage 2
and activated the scoped OFF decision at the start of stage 3 with a
controlled participant. In NPC Only, a player-started invitation waited
for the controlled Zoi to answer. **Keep protection on** recorded a
refusal without applying the scoped decision. A separate run nominated
an offscreen pair through a temporary fixture and went through the native
autonomous invitation, acceptance, and venue arrival. With another Zoi
controlled, the pair committed in stage 2 and activated the same scoped
decision in stage 3. The settings shortcut opened the panel in-game, and
choosing Off saved the setting only after Apply. The temporary mod was
removed and the development save's checksum was verified.

## Staged autonomous conception

The retail probe queued the stock **Suggest Having a Baby** interaction
with native `Autonomy` while a member of the pair was controlled. The
engine accepted and ran it and selected the unsuccessful attempt branch.
Separately, the native `Prepare` command and stock pregnancy-test buff
produced a hidden `PregnancyTest` with the expected genetic parent in two
fresh runs. One had a controlled participant. In the other, neither Zoi
was controlled and their household differed from the possessed household.
These were in-memory runs of the same build. The game's pregnancy
condition ran in the autonomous context in both.

Pregnancy accepts staged OFF only when SceneZOI's live policy receipt
matches this mod's accepted request for the exact action and pair.
The finish comes from the completing actor's active directed vaginal
action. At the time of these retail checks it also required a reviewed
scene identity. The same 10% draw and save-scoped claim apply as for the
player route. Staged agreements retain native `Autonomy` even when a player
supplied the answer. Once SceneZOI restores the Zois, eligibility checks
the native options again, including effective free will for the Zois who
decided autonomously. The native handoff happens after the journal
acknowledges the claim.

The integrated retail test used one disposable Save As slot with an
initialized journal. The fixture fixed the personality inputs and the
0.01 draw, nominated the pair, and steered venue selection to the reviewed
Standing Rear Sex route. Both cases used HZoi Gameplay's native
autonomous invitation, response, walk and normal plan cleanup.

- In **Full**, a controlled participant agreed in stage 2. The same
  scoped receipt applied in stage 3. The receiver stayed unpregnant while
  the passing roll was waiting for scene cleanup.
- In **NPC Only**, the pair agreed in stage 4 while the player controlled
  a different household. The finish matched the active scoped receipt.

Each run acknowledged one journal claim, called the native Autonomy
writer once, and read back the same expected genetic parent and hidden
`PregnancyTest` state, ready for the stock test.
Saving and reloading the Full run preserved that state, genetic parent
and settled journal record without another handoff.

## First Aid Kit prototype

The countertop `MedicalKit01` and wall-mounted `MedicalKit02` each append
the same adult player action to their native selection set. The action
plays a stock animation with its medicine scripts omitted. The stock
inspection and illness actions keep their usual conditions. Retail
reports the actor, bag and target on interaction events. The Lua binding
resolves the queue identity and the player play reason from the native
interaction before accepting its completion.

After a qualifying finish and clean cleanup, the save journal opens an
exposure with one draw and its original simulation tick. The window ends
720 in-game minutes after the finish, regardless of pause, fast-forward,
or day length. A completed dose covers prior exposures still within their
emergency contraception windows. Each exposure covered by a dose resolves
as `prevented_by_dose` at its deadline, including a saved draw of zero.
A draw that would already miss still offers the kit action. Without a
dose, a draw below 10% follows the existing claim and native eligibility
checks. An existing native pregnancy closes the pending exposure as ineligible.

The completed interaction evaluates one private moodlet for the person taking
the dose. An active Parenting ambition can produce sadness, or ambivalence if
the Zoi is worried, Risk-averse or a Perfectionist. Without that ambition,
those same signs of caution can produce relief. A Romantic or Adventurer can
reflect on the choice. Other profiles receive no moodlet. Restoring a saved
dose or reaching the deadline does not replay the reaction.

On an older save with no Pregnancy data, an ordinary save or Save As can
activate the journal without a reload. The live relay must already know
the journal view, and the game's SaveState collector must have taken a
valid snapshot from that same view. Lua fences the save before accepting
the new epoch. A replacement view can still become authoritative through
a valid native load. A pending row needs a matching native clean-Exit receipt
to open its window. A restored handoff claim stays inert.
A provisional or unverified view cannot offer the kit or start a native
pregnancy.

At clean Exit, after the eligibility recheck, Lua writes a tagged copy of the
window to the receiving Zoi. It contains both participants, the completion
and event IDs, the encounter origin used for the handoff, the exact draw and
the original simulation tick. On reload, Lua reads the current save's native
character tags once the journal is ready. A matching receipt fills a missing
row or advances its matching pending row. The log reports `exposure_recovered`.
Claimed, interrupted and settled rows keep their recorded outcome. The
receipt expires after seven game days and can be removed earlier once the
journal view acknowledges a state past the open window.
Older saves continue to use their stored open windows. Only encounters
completed with this build can supply a clean-Exit receipt for a missing row.

The kit becomes available once the authorized save view acknowledges the
original exposure. When the action finishes, Lua stamps a native entity
tag on the recipient for each exposure the dose covers before recording
the dose in the journal. The tag travels with the Zoi's saved state and
expires after seven in-game days. If the reloaded journal has yet to record
the dose, Lua checks for the exact tag before settling the original draw
and deadline. The Lua log records `exposures_treated` at completion and
`dose_recovered` when a native tag restores the dose to the journal.
The native handoff also rechecks the window immediately before its write
in case the simulation clock changed while the claim was pending.

In retail build `20261208.17895.W-364526`, both kits in the development
household completed their native action on a disposable copy. The test
used the reviewed Standing Rear Sex finish and a fixed draw of 0.05.
Either kit prevented pregnancy. The control run without a dose
started the hidden native test state with the expected genetic parent.
The countertop dose was exercised with the household's 24-hour day
setting and the wall dose with the 48-minute day setting. The encounter
tests used fast-forward and advanced the simulation clock past the
deadline to observe the outcomes directly.
The immediate-save test blocked the dose record before it reached
the journal view and saved as soon as the countertop action finished.
Reload recovered the dose from native state and kept the original draw
and deadline. The exposure settled without a pregnancy after the clock
passed that deadline. The previous build loaded the same save and
started a native pregnancy test using the journal row that predated the dose.

At the 96-minute setting, the QA fixture started an independent native
pregnancy while an exposure was open. Both kits hid and rejected the
action. The exposure closed as already pregnant and the native stage and
genetic parent stayed the same. The QA restored the user's day-length
setting after the tests.

### Guaranteed prevention retail retest

In **Pregnancy playtest 2**, the save request for the countertop dose was
accepted about 0.2 real seconds after the test observed native completion.
Reload restored the dose, the original draw, and the original deadline.
Both kit actions disappeared, and the exposure resolved as
`prevented_by_dose` at expiry. The wall kit completed on a fresh exposure
and produced the same expiry result. The new native **The Family I
Imagined** moodlet appeared for Minah with her active Parenting ambition.

In the original countertop position, both the stock **Check First Aid
Kit Condition** action and the mod's action stopped during the walk to
the kit. The dose test temporarily moved the same object to clear
kitchen floor space. The test restored its original transform afterward.

This retest waited for the kit to offer the dose before saving the
comparison point. At the time, an immediate save after scene Exit could
still contain only the pending cleanup row. The following clean-Exit
retest covers that race.

A naturally generated draw of 0.00144 was replayed from the same saved
window. Without a dose, the deadline started the hidden native pregnancy
with Jaewoo as the other genetic parent. Neither kit offered a dose
during that pregnancy. Minah's stock toilet test advanced her to
`PregnancyEarly`. On replay, the wall-kit dose survived an immediate save
and reload. At the same deadline, the same draw settled as
`prevented_by_dose` and Minah's native pregnancy state was `None`.

### Clean-Exit save regression

1. Observe one qualifying finish with protection off. Record the participant
   IDs, completion and event indices, draw and `exposed_at` from
   `attempt_evaluated`. Exit normally. Request the native save when SceneZOI
   reports completed cleanup, before selecting a Zoi or opening the kit.
2. Reload the same slot and select the receiver. Check the first restored
   journal snapshot, the eventual open row and both native First Aid Kit menus.
   If the first snapshot was missing the finish or still showed
   `pending_cleanup`, expect one `exposure_recovered` for that finish. The
   recovered row must have the original IDs, indices, draw and start tick.
3. As a control, save during the scene after the finish and before Exit.
   Reload and check that this finish contributes no window. Run the control
   with no other open encounters to check the kit menus directly.

In **Pregnancy playtest 2**, the previous package lost the entire entry
when saving about 0.19 seconds after the window opened. With the fixed
package, a normal immediate save restored the open row. Two more runs held
the journal request file read-only until the save finished, first after the
pending entry was cached and then before the finish. In both runs the game
accepted Save about 0.17 seconds after SceneZOI reported clean Exit. The
first snapshot on reload showed the pending entry and the missing entry,
respectively. Each produced exactly one recovery with the original draw
and simulation tick. Minah could use either kit. The interrupted-scene
control reloaded its pending entry with both kit options absent.

On replay of the missing-entry save, both kits offered Minah the dose
three game minutes before the original deadline. One minute past it, both
options had closed and the original draw of 0.16012691979191074 settled
as `roll_missed`. Use normal simulation speed while checking the kit menus
after advancing the clock so the game can refresh their availability.

## Native discovery and partner disclosure

The native handoff leaves the pregnancy in `PregnancyTest` with the
success-test action ready. Use `Bio:IsPregnant(true)` to check whether the
pregnancy is visible to the receiver. The unfiltered Bio flag already
reports the hidden pregnancy at handoff and is only useful for simulation
checks.

The B2 observer pairs the stock test's start and finish by bag, actor,
target, and queue ID when available. It reports `pregnancy_discovered`
when the successful toilet test changes the receiver's native visibility
and preserves parentage. It confirms the stock share-news action only
when the speaker already knows and the actual recipient is the genetic
partner. The observer checks the partner's native
`Pregnancy_HeardFromPartner` buff and its initiator before reporting
`pregnancy_disclosed`. The game can apply the buff during the conversation
and then report a canceled queue action. The buff records that the line
was delivered in that case. The observer records the native events.
Native disclosure eligibility and reactions apply.

The retail test used a reviewed SceneZOI encounter and a fixed passing
draw. The receiver's pregnancy was hidden, **Share News of Your
Pregnancy** was unavailable, and the partner had no heard-news buff.
The stock `Toilet04_Use_CheckPregnant_Success` moved the receiver into
`PregnancyEarly` without telling the partner. That split survived
saving and reloading. The native friend conversation then added the
heard-news buff to the unmarried genetic partner with the pregnant
Zoi as its initiator. A third Zoi remained uninformed.

## Native protection dialogue and memories

The player can initiate an independent decision with Barrier Protection's
ON/OFF switch. SceneZOI publishes the controlled Zoi's identity with the
committed switch change, including a change that completes after the
appearance handoff. That Zoi starts the exchange, cancels any pending
prompt, and the other participant's profile shapes the reaction.

The current build uses the controlled Zoi's native **Autonomy Options**.
When **Autonomy** and **Allow Pregnancy** are enabled, that Zoi can ask or
respond autonomously. Automatic removal requires both Zois' permission.
Pregnancy reads the autonomy state recorded before SceneZOI pauses
ordinary autonomy and rechecks live native permissions before committing
an automatic agreement.

If a partner asks the controlled Zoi and a player answer is needed, Pregnancy
opens a native Common ChoiceCard with the two portraits, localized
question, and contextual responses. inZOI pauses and resumes the game
through its own popup lifecycle. Each card has a negative timeout default.
A dismissal makes no choice.
Before accepting a response, Pregnancy rechecks the active session and
scene, the controlled responder, the directed pair, and the wearer's policy
revision and committed state. **Let’s go without it.** plays the reply before
committing OFF for that pair. On a host with `participant_policy_pair_scope`, the
agreement applies to later Barrier Protection actions between those Zois,
including oral activity before coitus. Each partner has its own committed
receipt. Conception still uses the directed vaginal action at task completion.
**Let’s keep it on.** plays the personality-shaped refusal and follow-up
while leaving the protection policy in place. A qualifying OFF finish
with a confirmed prompt agreement is player-authorized, including in an
NPC-started encounter. The encounter's recorded launch origin still
identifies the NPC.

In Pregnancy playtest 2, the native popup held the simulation clock and scene
task progress under `ChoiceCardPopup`. Accepting played Jaewoo's reply and
applied OFF. Declining or letting the timer expire kept protection on. A
direct switch after declining still applied OFF with Jaewoo's native Allow
Pregnancy disabled, and Minah responded. An accepted agreement also carried
through fellatio and back to the vaginal scene in the same session.
[Choice card manager](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2choicecardmanager/)

In retail build `20261208.17895.W-364526`, Minah clicked OFF while
Jaewoo wore protection. The switch receipt attributed the decision to
Minah. Her line appeared first and his reply followed 1.70 seconds
later. Both excitement tasks held at zero progression until dialogue
ended, then resumed.

This earlier autonomy test used the former mod settings and Minah's
active native Parenting ambition with high directed Romance. In NPC Only,
she asked to try for a baby and
protection stayed on until Jaewoo's player used the existing Barrier switch.
In Full, Jaewoo answered about 1.71 seconds later, and the readback
confirmed their agreement took protection off. Tests used a disposable
save and deterministic proposal jitter.

With lower directed Romance, Minah hesitated when Jaewoo used the
switch. It stayed OFF pending a new choice. In a separate fixture with a
cautious partner who was still close to Jaewoo, he turned protection
back ON after her reply. She acknowledged it in a second bubble, and
native Romance rose at cleanup. The native relationship command
requested +2 and applied the game's own scaling.

Protection exchanges use native relationship records, the same family
of entries the game uses to remember a vanilla proposal to have a baby.
A shared decision belongs to both participants, while later regret
belongs to the Zoi who feels it. A second retail run verified that the
manual agreement appeared in **Relationships → partner profile →
Relationship Log** after saving and reloading. Both participants kept
their directed records. A third household member received neither, and
the pair's Milestones remained empty. A Full-autonomy retest used the
native Parenting ambition and wrote the distinct decision to try for a
baby to both relationship histories.

The mod ships player-facing text in all 15 base-game languages. The native
`workspace/Content/StringTableExport` tables cover speech, choice cards, Relationship Log
entries, moodlets and the First Aid Kit. Add or update every translation when
editing a row, including its English `Entries` fallback and `Texts.en` value.
Use the native export culture names `en` and `ko` for those two languages.
Walkout notices live in `StopReasons.lua` and take their culture from the
game's setting. Keep `{leaver}` and `{partner}` in the named notices so the
mod can insert the two Zois' names.

Run `python tools/sync_speech_timing.py` after editing speech. It preserves the
English reading time and gives a longer translation the extra time it needs
in its own language. The native expiry uses the longest duration so the game
can keep each line visible even at higher simulation speeds. The test runner
checks that every native row has all 15 translations and that the generated
speech timings are current.
