# Development

## First checkpoint

The B2 add-on subscribes to SceneZOI's public completion events for all
sessions. It follows the directed coital action and reads committed
protection from the completing actor's row in the original event. It
writes `finish_observed` to the inZOI Lua log. The result categories are
`protected`, `unprotected_candidate`, `unknown_protection`, and
`unreviewed_finish`. A candidate is an input to a future native eligibility
check. This build does not roll, modify a Zoi, or write to a save. The
in-memory completion index prevents repeat observations during the current
Lua run. Save-scoped idempotency will need a proven native storage path
before conception can be enabled.

The reviewed case is HZoi 1.5.1's Standing Rear Sex loop
(`hzoi.standing_rear`), with SceneZOI 1.8.6 and Barrier Protection 1.0.0.
The reviewed scene declaration, serialized with recursive key sorting,
UTF-8 and no optional JSON whitespace, has SHA-256
`c4e95a88d4895f2b5577793c9ef0476dfa33eaeb23c9aa18942ac76f026d5b3e`.
The public API supplies the scene ID and event shape. It does not supply a
pack version or fingerprint. The checked scene identity is development
evidence and a future mutation path needs an additional trust decision.

## Offline tests

Run from the repository root with the installed ModKit's Lua DLL.

```powershell
python tests/run.py --modkit-root "S:/Epic Games/inZOIModKit"
```

`workspace/lua/B2/SceneZOIAddon/` is a copy of the public SceneZOI 1.8.6 SDK.
Keep it in sync with a reviewed upstream version.

## Prepare the first retail test

1. Create an empty Lua ModKit project for SceneZOI Pregnancy and copy in
   `workspace/lua/`. In `Meta/mod_manifest.json` declare dependencies
   `SceneZOI_93C44199`, `SceneZOIBarrierProtection_3548FC0E` and `HZoi_660649D8`.
2. Build a native local package and verify the exported dependencies and
   Lua binding. Install that package with the three dependencies enabled.
   The observer uses a B2 Stat component binding and needs no assets.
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
`PregnancyEarly` with the same genetic parent. The ordinary observer
continues to log finish decisions. The handoff helper has no production
caller yet.

A synthetic `Autonomy` context returned `true` for the played household
in this build even though the documented interaction condition can reject
that case. The helper records the native result and effective settings for
diagnostics. Autonomous writes stay disabled until a real interaction
context can distinguish the cases reliably.
[Native pregnancy condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/) ·
[Native pregnancy execution](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-pregnancy/)
