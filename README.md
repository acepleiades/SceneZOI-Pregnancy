# SceneZOI Pregnancy

**Design proposal · December 2026**

[Gameplay ideas and concrete Lua algorithms](docs/gameplay-and-algorithms.md)

SceneZOI Pregnancy gives conception a place in the story of a playable
encounter. *SceneZOI Impregnation* would describe the scope more precisely.
The mod decides whether an eligible SceneZOI encounter can start a pregnancy,
then hands the result to inZOI. The game owns pregnancy tests, progression,
birth, genetics, and the family tree.

In vanilla inZOI, **Suggest Having a Baby** already includes an invitation,
a possible refusal, a shared bed sequence, and a chance of success. Its bed
sequence is abstracted behind a heart. SceneZOI and a pack like HZoi let the
player see and influence the encounter itself. This mod makes that additional
detail matter. Two Zois might agree to try for a child, stop to discuss
protection, go ahead despite uncertainty, or learn later that an encounter
changed their plans. The choices should be interesting for players directing
a household and for players who prefer to watch its relationships develop.
[Native romance and conception study](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance.md#having-children) ·
[SceneZOI pregnancy Q&A](https://github.com/acepleiades/SceneZOI/blob/main/docs/gameplay-mod-ideas.md#how-would-you-create-a-pregnancy-mod-for-scenezoi)

## What one encounter could feel like

Two uncommitted lovers have strong Romance and share a home. One is ready to
try for a child. The other is fond of their partner and wants to wait. If
someone asks about removing protection, the other Zoi may decline. Keeping
it on can be a reassuring ending. Switching to an activity without conception
risk or ending the encounter are also valid outcomes. A Zoi can feel relieved,
disappointed, or closer to their partner after that choice, even when there
is no conception attempt.

In a different encounter, neither Zoi is actively trying, but they agree to
continue without a barrier. One takes the risk lightly and the other later
second-guesses it. An unexpected pregnancy is possible, including one the
receiving Zoi did not want. The result can prompt a private conversation,
time to think, or a request for support. The mod keeps that decision open.
It does not assign a relationship reward just because conception happened.

## How it fits into inZOI

- **Required.** [SceneZOI 1.8.5 or newer](https://github.com/acepleiades/SceneZOI/releases/tag/v1.8.5),
  [SceneZOI Barrier Protection](https://github.com/acepleiades/SceneZOI-Barrier-Protection/releases/tag/v1.0.0),
  and a content pack with a verified conception-capable finish. HZoi supplies
  the first supported scene. Barrier Protection 1.0.0 also requires HZoi for
  its attachment assets, even if another pack supplies the current animation.
- **Optional.** [HZoi Gameplay](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/encounter-design.md)
  supplies native invitations, venue selection, and encounters that fit the
  Zois' day. Pregnancy also observes manual SceneZOI sessions and sessions
  started by other compatible add-ons. An invitation to have sex leaves the
  decision about protection and trying for a child open.
- **Vanilla remains available.** The first version leaves Suggest Having a
  Baby, adoption, and medical conception in the game's hands. A later **Try
  for a Baby Together** interaction could reuse HZoi Gameplay's invitation
  and venue flow after both agree. It would start one SceneZOI encounter and
  settle through one conception path.

The native study found that unmarried pairs can use the ordinary paired
route at **Romance 50** without a named lover or engagement. At 60, the
documented row drops its refusal branch and weights success and an accepted
attempt without conception 70/30. The spouse rows use **Family 10** to enter
and **30** for the corresponding 70/30 branches. An NPC-only spouse row has
different prerequisites. These are interaction routing weights. In this mod,
Romance and Family help shape whether a Zoi will bring up having a child and
how they react to their partner. An otherwise eligible unplanned conception
can happen at a lower score. Marriage is unnecessary.
[Native relationship rows](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance.md#having-children)

The base game exposes **Allow Pregnancy** at individual, household, and
global autonomy scopes. The effective setting is the proposed gate for
autonomous attempts. The ModKit also documents a restriction in the native
`CanPregnancy` *interaction context* for autonomous attempts involving the
currently played household. The reported save, where an uncommitted lover
had two pregnancies with roommates following autonomous invitations, is a
specific case to reproduce. Check the acting household, effective option,
invitation branch, and whether the attempt was player-directed at handoff.
Until that distinction is verified, enable player-directed outcomes first
and leave offscreen conception from this add-on opt-in. Honor an effective
disabled setting for either participant in autonomous play. A player-directed
qualifying encounter can still carry risk with autonomy turned off.
Use verified start provenance for that distinction. Switching control to a
Zoi mid-session does not change how the encounter started. If a launcher
cannot identify an autonomous start reliably, defer that path until it can.
[Autonomy options](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b1/structs/fb1autonomyoption/) ·
[Effective autonomy resolver](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2autonomyoptionmanager/) ·
[Native pregnancy condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/)

## Protection choices and personality

Use the existing Barrier Protection switch for direct player control. When
the player turns OFF the barrier on the Zoi they control, treat it as that
wearer taking the initiative. When the player toggles a different wearer's
button, treat it as directing that wearer. The receiving Zoi's preference
still matters. A change caused by Auto as the session moves between activities
is a change of scene context. A scene that begins unprotected can invite a
reaction of its own, even if nobody touched the switch.

For negotiated and autonomous play, let either of the two Zois involved in
the directed action **ask to use a barrier**, **ask to remove it**, or
**object to continuing without it**. Give requests one response at a natural
break or shortly after a coital scene starts. Skip routine exchanges when the
current protection suits both. Use **Keep it on**, **Continue without it**,
or **Stop** when a decision needs a player. Offer a different activity only
if the current session has an appropriate route. If the partner declines an
unprotected encounter, the choices are to restore protection, change the
activity, or stop. NPCs never remove a barrier on behalf of a controlled Zoi
or overturn a manual setting through a silent roll. Limit prompts per pair
and session. A later attempt needs a changed situation, such as a new
encounter or an explicit request by the player.

Use **existing traits, characteristics, ambitions, and current context** as
soft weights. Read both directions of Romance or Family where relevant, plus
current emotion, privacy, and fatigue. Let the player express **Avoiding**,
**Open to it**, or **Trying** with this partner when that distinction matters.
An unexpressed preference stays uncertain. For example, a Rulebreaker might
be more willing to ask when the mood and relationship are favorable. The
same Zoi might keep protection on with a new partner. A Perfectionist with
an Avoiding preference might want to talk immediately, while a Recluse could
prefer to talk about it in private later. Verify any specific family-related
ambition in the game data before using it as a signal. The stock **Family
Happiness** label is a starting point. Read the active ambition item and
step before deciding whether it speaks to this situation. Traits and ambitions
can affect proposals, reactions, and timing. They leave reproductive odds
alone and never substitute for another Zoi's answer. We add no traits or
ambitions. [Native traits](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2traitcomponent/) ·
[Native ambitions](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2ambitioncomponent/) ·
[Active ambition query](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/cli/ambition/ambition-get/) ·
[HZoi Gameplay personality reactions](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/encounter-design.md#outcome-moodlets-and-personality)

**What needs a new integration.** Barrier Protection owns its policy.
SceneZOI's `set_participant_policy` accepts writes from the declared owner.
Pregnancy can read confirmed `on` and `auto` values now. Those snapshots
alone cannot reliably identify who requested a manual change or why. Start
with reactions to the observable state and neutral wording about its cause.
For negotiation, propose a narrow interface in which Pregnancy asks the
Barrier Protection owner to apply an agreed change. Tie the request to the
session, revision, wearer, participants, and a unique request ID. The owner
checks manual precedence and rejects stale requests. Continue on a confirmed
state change. A pending mesh swap or optimistic button repaint is still
pending. Cancel a request on Exit, navigation, loss of its participants, or
timeout. Bound controls do not emit the ordinary `panel_action_clicked`
callback, so source attribution needs to be supplied by the owner or host.
The first playable version can react to intentional changes where we can
identify them. Enforcing a partner's boundary needs a decision that can
take effect before the next qualifying finish.

Start autonomous negotiation in a ready scene. A guaranteed agreement before
the first coital scene needs a pre-entry hook or a cooperation point in the
launcher and Barrier Protection. Once playback is ready, SceneZOI's existing
`completion_hold` is a candidate for a brief pending decision or swap. Release
it after confirmation, rejection, timeout, or departure, and cap its duration
so a missed reply cannot stall an encounter. A deliberate decision to stop can
use the existing `interrupt` capability and `request_stop`. SceneZOI does the
normal cleanup. Start with a compact Scene Mode prompt or a pre-encounter
native conversation. Running a full vanilla conversation during a montage
needs its own test.
[Participant policy API](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#participant-action-policies) ·
[Bound controls and task holds](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md) ·
[Barrier Protection integration](https://github.com/acepleiades/SceneZOI-Barrier-Protection/blob/v1.0.0/README.md#integration)

## Which events can start a pregnancy

1. **Identify the finish.** Subscribe to `task_completed` across sessions.
   For `excitement`, use `Client.actions(event, participant_id)` to find a
   `vaginal_sex` action whose actor is the completing Zoi and whose target is
   the receiving Zoi. The performer field only describes movement. Support
   adult Zois and verify an internal finish from pack-authored metadata or
   a case reviewed for that pack version. The first reviewed case is HZoi
   **Standing Rear Sex**, where the finish was tested in place. A generic
   coital tag and a full meter leave the finish unknown. If a pack plays a
   separate climax after routing, qualify at the authored finish once that
   scene plays. A route selected in advance is insufficient evidence.
2. **Read protection at that moment.** Use the actor's row under
   `event.participant_policies["barrier_protection.external"].participants`.
   `on == true` skips the roll. `on == false` may qualify. A missing row is
   unknown and skips the roll. A skeleton mismatch can leave the original
   mesh in place with the wearer still protected in the event. An animation
   route change or later `get_session` may already describe a different
   moment. The earlier log-only in-game test observed one qualifying OFF
   completion and one protected ON completion and recorded the two different
   decisions without creating a pregnancy.
3. **Record one decision.** Check native reproductive eligibility and store
   the result keyed by host instance, session, completing actor, task,
   completion index, and distinct receiving Zoi. A scene can describe the
   same pair twice with different performers. Deduplicate that pair. Keep
   eligibility, the protection snapshot, and the roll together in a tested
   save-scoped journal. Repeat notifications, save/load, and a late observer
   must never create extra rolls. If an event is missed, a final completion
   counter cannot reconstruct the protection or finish at that time.
4. **Hand off after cleanup.** Revalidate both native entities, compatible
   physical capabilities, household capacity, and current pregnancy state.
   The current native condition expects a physical female/male pair. Use
   the game's pair check and the adult eligibility rule for this mod.
   Appearance bodies and attachment slots establish none of those. A native
   pregnancy that began meanwhile takes priority. Start one pregnancy on
   the receiver with the correct genetic partner through the tested native
   route, then confirm state and parent readback before settling the record.
   If the API returns ambiguously, inspect state before a retry. Defer while
   a required Zoi is unavailable, within a bounded lifetime. Failed or
   incomplete restoration must never trigger the same pregnancy again.

The first native prototype should compare B2 `FB2BioComponent:Pregnancy`
with the scripted `Prepare` and `Start` route on a disposable save. The Lua
method has no success return. `Prepare` stages genetics and `Start` enters
the native `PregnancyTest` state. Verify hidden-state readback with
`IsPregnant(false)`, the genetic partner, and native test discovery,
progression, and reload. A handoff that looks successful in Lua is not enough
evidence. Save isolation, retry identity, and recovery from a fork or rolled
back save are release checks. Keep the operational journal private and
separate from the player's memories. [SceneZOI completion and cleanup](https://github.com/acepleiades/SceneZOI/blob/main/docs/gameplay-mod-ideas.md#identify-the-right-completion) ·
[Bio component and pregnancy readback](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2biocomponent/) ·
[Native pregnancy commands](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-pregnancy/)

## Use the game's presentation where it works

The installed ModKit data already contains native pregnancy test and
in-person disclosure interactions, including family, friend, and partner
branches. Start with the native test and those disclosure scenes. Check
which moodlets, memories, and milestones they already give both Zois.
Add the mod's own feedback where it expresses something the game missed,
such as how a conversation about protection went. Discovery belongs to
the Zoi who tests. The partner gets news after disclosure, through a
conversation or a message chosen by the Zoi who knows.

| Feature | How it could play | ModKit route and evidence |
| --- | --- | --- |
| **Moodlets** | *Glad We Talked*, *Second Thoughts*, or *Not What I Planned*. Use them when a choice lands or when the Zoi learns an outcome. An anxious moodlet after a decision expresses uncertainty. | HZoi Gameplay already uses `FB2BuffComponent:AddBuff` and authored moodlets. This is the first presentation layer to build. [Buff API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2buffcomponent/) · [Existing HZoi usage](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/WitnessNative.lua) |
| **Speech and inner thoughts** | A brief localized question during a decision or a small uncertainty icon afterward. Save distinctive thoughts for moments that matter. | `AddSpeechBubble` uses authored localized entries and has an existing HZoi Gameplay precedent. `AddInnerThoughtIcon` provides a one-time icon bubble. Check they render during Scene Mode before using them there. An icon can accompany a decision control. [Speech bubbles](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addspeechbubble/) · [Inner thought icons](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addinnerthoughticon/) |
| **Smartphone texts** | A Zoi can ask to talk later, check in after an awkward encounter, or choose to share news after discovery. A reply can offer to talk in person. | ModKit supports authored `CustomMobileMessage` rows and a B2 mobile message component. Prototype sender and receiver attribution, contacts and blocks, reply routing, cooldowns, and history across load. Keep the conversation between the people who know. [Message data](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/structguide/custommobilemessage/) · [Mobile message component](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2mobilemessagecomponent/) |
| **Memories** | Record a rare shared decision or a disclosure once the Zoi experienced it. Use native pregnancy and birth milestones when the game already records them. | Native memory and milestone APIs are documented, but the 0.12 changelog deprecates legacy `AddMemory` paths. Prototype the current relationship-record or milestone path and verify the UI, persistence, localization, and visibility by owner. A passing prototype is needed before promising custom memories. [Memory API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2memorycomponent/) · [ModKit 0.12 changes](https://mod-docs.playinzoi.com/docs/modkit-docs/changelog/0-12-0/changelog/) |

New urges are out of scope. The native presentation for a new urge and the
urge shelf are unavailable through the Lua surfaces we can use here. There
is enough room for expression in ordinary interactions, moodlets, speech,
texts, and potentially memories. HZoi Gameplay could use the same presentation
patterns later, with its own encounter facts and without requiring Pregnancy.

## Time, discovery, and emergency contraception

Read the inZOI simulation clock for deadlines. At the default **48-minute
day**, treat each day as a large slice of a Zoi's life, roughly a year for
pacing. Aging, day length, and fast-forward can differ by save. Keep
negotiation short enough to fit the encounter and use in-game hours for
follow-up opportunities. Pause and time outside a running save should leave
them unchanged. Save and reload must preserve the same deadline and draw.
Keep a private discovery or reply available after fast-forward or a household
switch. Keep pregnancy duration and testing on the game's own schedule.
[Default day length](https://playinzoi.com/en/news/9309) ·
[B2 simulation clock](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2timemanager/)

**Emergency contraception is a follow-up feature.** Prototype **Take
Emergency Contraception** on the vanilla First Aid Kit. KRAFTON documents
the kit as an interactable Build Mode object. Its usual medicine actions are
disease-gated, so add a distinct adult self-use option for a recent eligible
exposure. Exported retail data points to `MedicalKit01` and `MedicalKit02`,
the countertop and wall kits. Prototype appending a namespaced interaction
to each normal `ObjectSelectionSet`, following HZoi Gameplay's append
pattern. Use the B2 `interaction.finished` callback to confirm the queued
action and recheck the Zoi, kit, and deadline before settling it. Verify
ordinary medicine and compatible kit add-ons still work. A
native self-interaction or inventory item is a fallback if adding an option
to the existing kit is incompatible. Display a practical in-game deadline
to the Zoi who can act, without revealing whether the encounter would have
led to pregnancy. Test the window against sleep, speed changes, and access
to a kit in ordinary play. [Vanilla First Aid Kit](https://playinzoi.com/en/news/11172) ·
[Selection-set schema](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b1/structs/fb1objectselectionsettablerow/) ·
[Existing append example](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/Content/JsonPatch/ObjectSelectionSet_patch.json)

This feature requires a **pending pre-pregnancy exposure** before native
handoff. Resolve one recorded exposure or its draw through the configured
prevention rule during that window. Taking the pill consumes the action once
and affects only eligible prior exposures. A later encounter is separate.
Its availability must be independent of the hidden draw. Never cancel or
modify an existing native pregnancy, including one started by vanilla or
another mod. Prototype the delayed handoff before committing to this
feature. The initial version can hand off immediately after successful
cleanup. Abortion is outside the scope of this mod.
[Emergency contraception and established pregnancy](https://www.who.int/news-room/fact-sheets/detail/emergency-contraception)

## Build and verify in this order

1. **Prove the native handoff.** Use disposable saves and forced test outcomes
   to confirm the intended parentage, native test discovery, continued
   pregnancy, and reload. Verify a full household, an existing hidden
   pregnancy, duplicate events, a save fork, and a cleanup or transport
   failure. Check native and add-on autonomy in the reported roommate case
   and in an inactive household.
2. **Make the first playable loop.** Support the reviewed HZoi finish,
   committed protection, and one roll. Add a small set of outcome-neutral
   protection reactions and trait-sensitive discovery moodlets. Test manual
   and HZoi Gameplay starts, protected and unprotected finishes, a skeleton
   mismatch, a non-coital finish after coitus, and more than one potential
   partner. Tune rates against what happens across several household days.
3. **Add decisions the characters can initiate.** Prototype the negotiated
   barrier bridge and test two NPCs, a player participant, incompatible
   preferences, early Exit, manual overrides, and an autonomy toggle change
   mid-session. Use one traceable signal per choice. Expand to phone and
   memory surfaces only after the native presentation works.
4. **Add the First Aid Kit option if it holds up in play.** Verify one dose
   per completed action, expired windows, concurrent exposure and queued
   actions, and native pregnancy occurring during the window. Test the
   window at the default day length, a longer day, and with fast-forward.

In playtests, ask what players decided, how the other Zoi responded, and
what they did afterward. Watch a planned attempt, an unplanned outcome,
and a protected encounter that still mattered. If participants only
remember rerolling, reading a popup, or racing the clock to clear a task,
revise that part of the design.

## License

SceneZOI Pregnancy is licensed under **GPL-3.0-only**. See [LICENSE](LICENSE).
The required mods and their assets retain their own licenses.
