# Conversations in group scenes

Jaewoo and Minah can discuss protection while a third Zoi participates in the scene. Pregnancy reads the anatomical `actor` and `target` of each `vaginal_sex` action. The optional `performer` designates who leads the animation. A scene in which Minah leads the movement can still identify Jaewoo as the wearer and Minah as the recipient.

The same pair supplies the two personalities, the barrier choice, the Relationship Log recipients and the potential genetic parents. A player controlling a third participant can watch an autonomous exchange. A click from that participant does not supply a spoken answer on behalf of either partner. Each wearer has a separate protection control. If one wearer has two possible recipients at the same instant, Pregnancy skips that ambiguous contact. A separate action involving another wearer can continue independently.

An agreement follows the partners through navigation. A change of partner restores automatic protection and gives the new partner a separate decision. Returning to a prior pairing can restore its agreement while the same participants still have permission to decide for themselves. A manual choice takes precedence for that wearer.

HZoi Gameplay can also declare an intended couple before contact. When a stage names a larger group and gives no directed contact yet, Pregnancy waits for the action to identify the partners. During a conversation the mod holds the participants' active excitement tasks so another participant reaching completion cannot cut off the reply.

## Declaring an internal finish in a content pack

On a loop where the actor's excitement completion represents an internal vaginal finish, add the following metadata to that action. Replace the example role names with the names in the scene.

```json
{
  "type": "vaginal_sex",
  "actor": "wearer",
  "target": "partner",
  "addon_data": {
    "scenezoi.pregnancy": { "version": 1, "finish": "internal" }
  }
}
```

The actor's excitement task must report the `orgasm` completion event. Declare the finish on the loop where it happens. Leave it unspecified on withdrawal, external finishes and transitions. If the same action appears more than once for one wearer, each declaration must agree. HZoi's previously reviewed Standing Rear Sex loop retains its existing identity check. Pregnancy still checks the encounter origin, barrier state and both Zois' eligibility before opening an emergency contraception window.

## When a Zoi ends the encounter

The shared SceneZOI panel can tell the player who stopped and why. For example, “Minah ended the encounter after Jaewoo removed the condom.” When the partner who asked is the one to leave, the wording changes to “Jaewoo ended the encounter after Minah asked to keep the condom on.” The notice appears after cleanup. Background endings follow SceneZOI's usual visibility rules.

English is the development language. Translators can add a culture to `StopReasons.lua`, reorder `{leaver}` and `{partner}`, and translate the unnamed fallbacks. SceneZOI supplies the localized “Session ended” heading. The stable reason for gameplay integrations is `protection_disagreement`.

## Reaction playtest

In *Pregnancy playtest 2*, a temporary add-on passed 20 exchanges through the dialogue selector and SceneZOI speech queue. Minah and Jaewoo alternated as the first speaker. The native speech UI showed all 40 deliveries in order, with an empty interval between adjacent bubbles and one mod bubble visible at a time. Its UI inspector abbreviates long text at 60 characters. Every displayed prefix uniquely identified its English row.

| Exchange | Bubbles exercised |
| --- | --- |
| Wanting a baby | Question and mutual agreement, direct proposal and reluctant yes, candid proposal and declaration of love |
| Sensation | Question and simple yes, direct proposal and eager yes |
| Thrill | Question and worried hesitation, direct proposal and refusal followed by the asker's departure |
| Closeness | Question and warm yes, direct proposal and tired hesitation, candid proposal and risk-specific refusal followed by reassurance |
| Swept up in the moment | Question and anxious yes, direct proposal and refusal followed by agreement to keep protection |
| Unknown motive | Generic question and undecided reply |
| Waiting for the player | One question, followed by an answer only after the player used the switch |
| Player removed the condom | Declaration followed by hesitation, objection or an angry departure |
| Player put the condom back on | Restoration alone and restoration with a grateful reply |

The replay selected the rare branches explicitly. Separate encounters used the installed mod, native traits, moods, Romance, Parenting ambition, the real barrier control and each Zoi's autonomy setting. The player-answer scenario waited for Jaewoo's click. A tired response deferred the proposal to a later beat. The native Romance stat decreased after a refusal that stung and increased after accepted reassurance. Ten game minutes after a reluctant agreement, Minah received the Second Thoughts moodlet.

The [dialogue cases](../tests/fixtures/dialogue-cases.lua) are also run with the speaker roles reversed in the ModKit Lua suite. Adding a speech row without a case fails the suite.

The group playtest used standing-idle animations and explicit action metadata. With Xinyu watching, Jaewoo and Minah reached a mutual decision. Switching the target to Xinyu produced a separate exchange. Switching back to Minah restored the first agreement without another question. At Exit, the two completed finishes opened separate windows for Minah and Xinyu and produced the corresponding records for both sides of each relationship. Removing the finish annotation produced `unreviewed_finish`.

In a three-Zoi scene with two wearers, changing protection for the wearer involved in a separate anal action produced no pregnancy dialogue or exposure for that wearer. In a four-Zoi scene, Minah changed both wearers’ controls one second apart. Xinyu answered Minah’s first request with an objection. Minah spoke again and Jaewoo gave a reluctant yes. Jaewoo’s finish opened a window for Minah. The fourth Zoi received no lines. SceneZOI restored every participant on exit in both tests.

Both walkout sentences above appeared in the native end panel with the expected names. A separate fixture passed all 26 Relationship Log record types, including the three older records, to the native game. The game accepted each record for the specified owner and partner. The directed records produced by the partner-switch test were checked separately.

Minah also used the countertop First Aid Kit five times from the same unsaved starting point. The native game applied regret, mixed feelings, relief and reflection under the corresponding ambition, personality and mood conditions. With a neutral profile the dose still counted and produced no custom moodlet. The kit was temporarily moved to an accessible position for these reaction tests.
