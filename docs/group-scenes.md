# Conversations in group scenes

Jaewoo and Minah can discuss protection while a third Zoi participates in the scene. Pregnancy reads the anatomical `actor` and `target` of each `vaginal_sex` action. The optional `performer` designates who leads the animation. A scene in which Minah leads the movement can still identify Jaewoo as the wearer and Minah as the recipient.

The same pair supplies the two personalities, the barrier choice, the Relationship Log recipients and the potential genetic parents. A player controlling a third participant can watch an autonomous exchange. A click from that participant does not supply a spoken answer on behalf of either partner. Each wearer has a separate protection control. Pregnancy skips an ambiguous finish when one wearer has multiple possible recipients or when the wearer has both a vaginal and an anal action active. A separate action involving another wearer can continue independently.

An agreement follows the partners through navigation. When the wearer
changes partners, the new partner's existing decision applies. Without a
decision for that pair, the automatic policy applies. Returning to a prior
pairing can restore its agreement. A manual choice or a return to AUTO
changes only the addressed pair. When one wearer has simultaneous contacts
with several partners, SceneZOI can apply a shared choice only if all
contacts resolve to the same mode. Otherwise the automatic action rules
apply. The button needs a single identifiable partner.
[Barrier Protection controls](https://github.com/acepleiades/SceneZOI-Barrier-Protection#in-game)

Switching OFF during a supported oral or anal scene,
or an explicit lead-in with an unambiguous pair, carries the question to
the first vaginal scene for that pair when AUTO would restore protection
and pregnancy is still a concern. Protection is on during the review.
The other Zoi can react autonomously or answer the game's choice card.
Switching partners before the next scene keeps the earlier choice
with the original partner. This also works when the player navigates
manually. [Lead-in review source](../workspace/lua/B2/SceneZOIPregnancy/NonCoitalProtection.lua)

AUTO resolves separately for each partner and action. Suppose an optional
mod marks Jaewoo and Minah as unable to conceive together. They can
still use protection. Pregnancy skips their discussion, pregnancy roll
and new First Aid Kit window. Jaewoo and Xinyu can still qualify. A
rule that marks Jaewoo himself as infertile would cover both pairs. An
ordinary AUTO rule that turns protection off leaves pregnancy possible.
[How to scope a rule](development.md#add-a-fertility-rule)

HZoi Gameplay declares an intended couple before contact. When an
encounter declares a larger roster without directed contact, Pregnancy
waits for the action to identify the partners. For a visible conversation
the mod holds the scene's active excitement tasks so another participant
reaching completion cannot cut off the reply.
[HZoi Gameplay stage intent](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/autonomous-scene-start.md)

## Supporting conception in a content pack

Use SceneZOI's standard `vaginal_sex` action on the loop where that activity takes place. Set `actor` to the male Zoi's role and `target` to the receiving Zoi's role. When the actor's excitement task emits `orgasm` in that loop, Pregnancy reads the committed barrier state for the actor from the same event. The action and task are sufficient for standing, bed and sofa scenes. Two entries describing the same pair count as one finish even if their performers differ.

When the activity changes, give the new loop actions that describe what is happening. A finish after switching to a non-coital loop follows the new action list. Pregnancy checks the encounter origin, barrier state and both Zois' native eligibility before opening an emergency contraception window.

The pair checks apply to the two Zois in the directed action. A third
participant's body age, relationship and autonomy cannot supply a missing
permission for either partner. After clean exit, control each eligible
recipient separately to check the First Aid Kit. A dose only covers the
current recipient's open windows.
[Eligibility and First Aid Kit checks](development.md#eligibility-and-first-aid-kit-checks)

[Authoring directed actions in SceneZOI](https://github.com/acepleiades/SceneZOI/blob/main/docs/scene-metadata.md#author-role-specific-facts) ·
[Excitement completions](https://github.com/acepleiades/SceneZOI/blob/main/docs/scene-tasks.md#completion-and-subscriptions) ·
[Pregnancy observer](../workspace/lua/B2/SceneZOIPregnancy/Observer.lua)

## When a Zoi ends the encounter

The shared SceneZOI panel can tell the player who stopped and why. For example, “Minah ended the encounter after Jaewoo removed the condom.” When the partner who asked is the one to leave, the wording changes to “Jaewoo ended the encounter after Minah asked to keep the condom on.” The notice appears after cleanup. Background endings follow SceneZOI's usual visibility rules.

The notice follows the game language. Translators can reorder `{leaver}` and `{partner}` in `StopReasons.lua` to suit each language. SceneZOI supplies the localized “Session ended” heading. The stable reason for gameplay integrations is `protection_disagreement`.
[Localized walkout source](../workspace/lua/B2/SceneZOIPregnancy/StopReasons.lua) ·
[SceneZOI add-on controls](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md)

## Reaction playtest

These playtests record the behavior of the builds under test. The release
uses the native choice card when a controlled Zoi needs a player answer.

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

The group playtest used standing-idle animations and explicit action metadata. With Xinyu watching, Jaewoo and Minah reached a mutual decision. Switching the target to Xinyu produced a separate exchange. Switching back to Minah restored the first agreement without another question. At Exit, the two completed finishes opened separate windows for Minah and Xinyu and produced the corresponding records for both sides of each relationship. In that prototype, removing the finish annotation produced `unreviewed_finish`. The current rule uses the standard action and task event.

In a three-Zoi scene with two wearers, changing protection for the wearer involved in a separate anal action produced no pregnancy dialogue or exposure for that wearer. In a four-Zoi scene, Minah changed both wearers’ controls one second apart. Xinyu answered Minah’s first request with an objection. Minah spoke again and Jaewoo gave a reluctant yes. Jaewoo’s finish opened a window for Minah. The fourth Zoi received no lines. SceneZOI restored every participant on exit in both tests.

Both walkout sentences above appeared in the native end panel with the expected names. A separate fixture passed all 26 Relationship Log record types, including the three older records, to the native game. The game accepted each record for the specified owner and partner. The directed records produced by the partner-switch test were checked separately.

Minah also used the countertop First Aid Kit five times from the same unsaved starting point. The native game applied regret, mixed feelings, relief and reflection under the corresponding ambition, personality and mood conditions. With a neutral profile the dose still counted and produced no custom moodlet. The kit was temporarily moved to an accessible position for these reaction tests.
