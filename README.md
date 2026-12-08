# SceneZOI Pregnancy

**Design proposal · December 2026**

[Gameplay ideas and concrete Lua algorithms](docs/gameplay-and-algorithms.md)

[Development checkpoint and test instructions](docs/development.md)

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
changed their plans. The choice can be reasoned, impulsive, or made for different reasons on
each side. The player may direct it, witness it, or learn about it later.
[Native romance and conception study](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance.md#having-children) ·
[SceneZOI pregnancy Q&A](https://github.com/acepleiades/SceneZOI/blob/main/docs/gameplay-mod-ideas.md#how-would-you-create-a-pregnancy-mod-for-scenezoi)

## What one encounter could feel like

Two uncommitted lovers have a strong Romance score and live together. At the
last lead-in to a staged encounter, one asks whether they can go without
protection. She is thinking about having a child. He hears a chance to be
closer and says yes. They start the coital scene without a barrier. To the
player it looks like one shared decision, with two different reasons.
Later he asks what she meant. By then she may be less sure herself.

A Rulebreaker with a less familiar partner leaves protection on at first.
Late in the encounter, the Rulebreaker gets carried away and asks to remove
it. The partner has been enjoying the moment and gives a hesitant yes.
They can still end the encounter without a pregnancy. Either Zoi can wake up
feeling that they took a risk they did not mean to take. If a pregnancy
follows, discovering it and deciding whom to tell are separate moments.

Another pair makes the same choice and feels closer afterward. A third pair
ends the scene after a refusal. Their reaction can be awkward, resentful,
relieved, or affectionate. A memorable encounter can end before there is
ever a roll.

## How it fits into inZOI

- **Required.** SceneZOI 1.8.5 or newer, SceneZOI Barrier Protection, and a
  content pack with a verified conception-capable finish. HZoi supplies the
  first supported scene. The current development build also needs
  SceneZOI's `scene_identity` and `session_start_origin` API features.
  The confirmation button also uses `participant_policy_delegation` and
  a Barrier Protection build that delegates its protection policy to
  Pregnancy. Barrier Protection 1.0.0 requires HZoi for its attachment assets.
  [SceneZOI](https://github.com/acepleiades/SceneZOI/releases/tag/v1.8.5) ·
  [Barrier Protection](https://github.com/acepleiades/SceneZOI-Barrier-Protection/releases/tag/v1.0.0)
- **Optional.** HZoi Gameplay is an example of a launcher that fits intimate
  encounters into the ordinary lives of the Zois. Its stages give this mod
  better places to pick up a conversation. Manual SceneZOI sessions and other
  compatible launchers can use the same protection decisions in coital
  scenes. SceneZOI Pregnancy adds its choices to the encounter already
  under way. Vanilla Suggest Having a Baby, adoption, and medical
  conception keep their native interactions.
  [HZoi Gameplay encounter design](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/encounter-design.md)
- **Relationships inform the desire.** A Zoi can want a child with a partner
  outside marriage, and a committed partner can be unsure. The native
  interaction study gives context for willingness to bring up children.
  Read each Zoi's own Romance or Family score as one influence. An
  otherwise eligible unplanned conception can happen at a low score.
  [Native romance and conception study](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance.md#having-children)

### Autonomy and who decides

Press **Ctrl+Alt+P** in Live Mode or enter `pregnancy.settings` in the
inZOI command console to open SceneZOI Pregnancy Settings. Choose a mode
and select **Apply**. The setting starts at
**Off** and applies across saves. [Opening the inZOI console](https://playinzoi.com/en/guide/cheats)

With **Autonomous Protection Decisions** on, eligible NPCs can initiate or
answer requests during a scene. The mod reads the effective native
autonomy option for the acting Zoi. If either participant has native
**Allow Pregnancy** disabled, an autonomous decision cannot authorize
removal for conception-capable activity. A verified player choice can still
carry risk. Track who authorized the change separately from who launched the
encounter. HZoi Gameplay's stage automation tells us how the playback is
directed. The launcher still needs to identify a player start or NPC start.

The setting has three modes. **Off** leaves requests to the player. An
NPC can still respond when the player asks. **NPC Only** lets unpossessed Zois decide for themselves and gives the
player the answer for a controlled Zoi. **Full**, which the player must
enable, can also let the currently controlled Zoi ask and answer on their
own. A manual choice takes precedence over a pending autonomous one. Keep
the Barrier Protection switch for directly controlling the wearer. Either
partner can ask. Let two autonomous Zois complete the exchange without a
panel prompt.

The mod asks inZOI's native `CanPregnancy` condition about the actual pair.
The retail build accepted the staged handoff both with a controlled
participant and with the pair in an inactive household. Starts without
verified provenance stay in observer mode for conception. Switching
control mid-scene does not change how the encounter began.
[Effective autonomy resolver](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2autonomyoptionmanager/) ·
[Native pregnancy condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/) ·
[Retail handoff checks](docs/development.md#staged-autonomous-conception)

## Why a Zoi might ask

Calculate **each Zoi's motive** from existing traits, characteristics,
ambitions, mood, their view of the relationship, and how the encounter is
going. A single request may carry several motives. A reply may be driven by
something else entirely. Use the leading motive in a speech bubble or
later thought if it fits what the Zoi is willing to say aloud.

- **Want a child now.** A Zoi explicitly trying with this partner is more
  likely to ask. An active, verified Parenting ambition step and strong
  directed closeness can make the idea feel timely even when the player
  has set no explicit intention. Low familiarity makes this less common.
- **Want the experience without it.** An Adventurer or a Zoi with the
  Flirt characteristic can value the sensation, especially late in an
  encounter. Either partner can have this reason.
- **Want the thrill.** A Rulebreaker can be drawn to a choice precisely
  because it feels risky. A rising level of excitement can make this
  overtake an earlier preference to be careful.
- **Want to feel close or wanted.** A Charmer or a Zoi with the Needy
  characteristic can read the change as a sign of closeness. Their
  partner might read it very differently.
- **Get swept up.** A Zoi can act on a rising impulse in the final stage.
  When they feel differently afterward, the earlier choice remains real.

An individual can be **Avoiding**, **Open to it**, or **Trying** with a
partner. Those are standing intentions. An Avoiding Zoi can agree in a
charged moment and regret taking the chance. An explicit refusal in this
encounter stays in effect until that Zoi clearly reopens the decision.
High Romance or a pregnancy-related goal does not stand in for an answer.
Traits shape the decision and the reaction. The probability for a given
eligible finish is configured separately.
[Native traits and characteristics](https://playinzoi.com/en/guide/cheats) ·
[Native ambitions](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2ambitioncomponent/) ·
[Exact scores and examples](docs/gameplay-and-algorithms.md#native-personality-inputs-and-decision-rules)

## When the conversation happens

- **Beginning of the coital scene.** Ask during its first ready loop, or
  reveal a choice both made during the last lead-in stage. A short
  exchange can show that both said yes for different reasons. A staged
  encounter may start unprotected when the decision and actual policy
  have already been confirmed. A generic Auto change supplies the scene
  state independently and carries no invented agreement.
  If the scene happened away from the player, leave the conversation
  there. The player can learn about a pregnancy through inZOI when
  they later control the Zoi, as in the five-roommate save.
- **A change in the moment.** An actual change of stage or an increase in
  excitement can make a late request feel different from the opening.
  Allow up to three approaches total, with a new approach only after
  hesitation or deferral and a genuine change of stage or intensity.
  Each approach can make a different appeal. A firm no ends the
  persuasion. A Zoi can withdraw a yes. Offer restore protection, a
  suitable change of activity, or stop as the situation warrants.
- **Afterward.** Use one short exchange during playback. Let the deeper
  conversation happen later, when the Zoi can be excited by what happened,
  worried, disappointed they were turned down, angry at themself, or
  surprised by how differently their partner understood it. Regret can
  arrive after the encounter even if it never produced an eligible
  finish. Discovery can change how a Zoi feels again.

A planned schedule can advertise which stage is a lead-in or a late beat.
Check actual scene actions when opening a decision. HZoi Gameplay runs four
playback stages and can stay in the same scene or take a fallback route.
Use `plan_stage_changed` to mark timing and a ready scene snapshot to
confirm coitus. For manual sessions, use first ready entry and one later
rise of the relevant `excitement` task if available. Scene progression
chooses when to talk. A verified finish is still needed to record exposure.
[HZoi Gameplay stage builder](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/EncounterArguments.lua) ·
[SceneZOI plans and events](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md)

### Dramatic tone and consequences

Aim for a tone about three quarters of the way toward messy emergent
stories. Give impulsive agreements and motives that pull in different
directions enough room to happen. Many encounters should still pass
without a discussion. Among encounters with a consequential decision,
complications should be common. The target is a tone for the stories
players remember, with a separate probability for pregnancy. A joint yes
can lead to regret on one side, relief on the other, and an outcome
neither expected. A pregnancy can be wanted by one Zoi and unwanted by
the other. The first playable version includes a few small Romance or
Friendship changes. A respectful refusal can sting if the suggestion
meant a lot to one Zoi and the reply leaves an awkward moment between
them. An honest reassurance can bring them closer even if they keep
protection on. Private disappointment and regret can differ between the
two Zois. Use their own moodlets for those reactions and apply relationship
changes to exchanges they both experienced.

### What needs a new integration

Barrier Protection owns its policy. SceneZOI's `set_participant_policy`
accepts writes from the declared owner. Pregnancy can read committed
`on` and `auto` today. Source attribution, applying an agreed change,
and holding a planned choice across stage entry need a small owner
interface. Send the session, revision, directed pair, wearer, expected state,
and unique request ID. Validate both answers and ownership before applying,
then confirm from the committed row. A pending mesh swap or optimistic
button repaint has no authority over the simulated state.

Enter a planned coital scene unprotected only after the launcher and owner
can confirm the decision before entry. Once playback is ready in an
ordinary encounter, test a brief `completion_hold` while a request is
actually pending. Release it on confirmation, rejection, timeout, Exit,
navigation, or loss of participants. Show a short localized speech bubble
on each Zoi during the scene. Use an owned panel choice for the player
and as a fallback if bubbles interfere. A stop can use `request_stop` and
normal SceneZOI cleanup. Protect each wearer's shared policy against
conflicting decisions in multi-Zoi scenes.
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
   For a staged HZoi Gameplay decision, the OFF receipt must match a
   confirmed agreement for that exact pair and action. A verified finish
   can qualify in the foreground or offscreen.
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
   pregnancy that began meanwhile takes priority. After successful
   restoration, wait for the active save's journal to acknowledge the
   attempt. If saving interrupts that wait or a Zoi becomes unavailable,
   end the attempt. Reloading a pending attempt or an acknowledged claim
   preserves the record without rolling or trying again. If the claim
   is still valid, start one pregnancy with the correct genetic partner
   through the native route and confirm state and parent before settling
   the record. Handle an ambiguous native result by reading back state.
   The first playable loop uses no automatic retry.
   The staged protection path uses native Autonomy and rechecks the
   game's Allow Pregnancy option for both Zois and effective autonomy for
   anyone who made an autonomous decision.

The retail prototype used native `Prepare` to stage the genetic partner
and the stock `PregnancyTest_Success` buff to start the hidden test stage.
It verified `IsPregnant(false)`, the genetic partner, the native toilet
test, progression, and reload on a disposable save. Save isolation,
attempt identity, and recovery from a fork or rolled-back save remain
release checks. Keep the operational journal private and separate from
the player's memories. [Development results](docs/development.md#native-handoff-checkpoint) ·
[SceneZOI completion and cleanup](https://github.com/acepleiades/SceneZOI/blob/main/docs/gameplay-mod-ideas.md#identify-the-right-completion) ·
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

## First protection conversation prototype

Either adult in a foreground picker or verified HZoi Gameplay encounter
can ask once the directed coital loop is ready and the wearer has protection
on. The partner's own native traits, relationship, mood and excitement shape
their reply. A later beat can reopen a hesitation within the three-approach
limit. A firm refusal ends requests. You can reassure a partner who
expresses a concern while keeping protection on. An agreement offers a
separate confirmation through Barrier Protection. Changing scene, control
or protection cancels the pending approval.

After the encounter, some Zois can have second thoughts about a decision
they actually carried out. A significant shared refusal or appreciated
reassurance can affect native Romance. The reviewed Standing Rear Sex
finish can start an ordinary inZOI pregnancy after a passing draw and
clean scene Exit. For an existing save, save once with Pregnancy enabled
and reload it to initialize the journal that authorizes the handoff.
[Development results and supported scenes](docs/development.md#first-playable-handoff-and-conversation-outcomes)

## Build and verify in this order

1. **Prove the native handoff.** Use disposable saves and forced test outcomes
   to confirm the intended parentage, native test discovery, continued
   pregnancy, and reload. Verify a full household, an existing hidden
   pregnancy, duplicate events, a save fork, and a cleanup or transport
   failure. Test ordinary Exit with an acknowledged claim and Save
   interrupting the same Exit path while its claim awaits acknowledgement.
   Check native and add-on autonomy in the reported roommate case and in
   an inactive household.
2. **Build the first playable loop.** Support the reviewed HZoi finish,
   committed protection, and one roll. Add in-scene requests, a small set
   of distinct motives, delayed regret, and bounded relationship changes.
   Test a protected encounter that still matters, a hesitant yes that
   leads to regret without a finish, an unwanted pregnancy, and a warmly
   resolved refusal. Test skeleton mismatch and multi-Zoi decisions.
3. **Prove autonomy and staged timing.** Prototype the barrier-owner bridge
   and a confirmed decision in an HZoi Gameplay lead-in. Test a late
   request, the three-approach limit, firm refusal, manual override in
   Full mode, an offscreen start in the roommate household, a switch of
   control, and a setting change mid-session. Expand to phone and memory
   surfaces after the native presentation works.
4. **Add the First Aid Kit option if it holds up in play.** Verify one dose
   per completed action, expired windows, concurrent exposure and queued
   actions, and native pregnancy occurring during the window. Test the
   window at the default day length, a longer day, and with fast-forward.

In playtests, ask what players decided, how the other Zoi responded, and
what they did afterward. Watch a shared plan with different motives, an
offscreen surprise, and a protected encounter that still mattered. Review
how often the interesting decisions are complicated and whether ordinary
encounters can still pass quietly. If people mostly remember rerolling,
repeated prompts, or a countdown, revise that part of the design.

## License

SceneZOI Pregnancy is licensed under **GPL-3.0-only**. See [LICENSE](LICENSE).
The required mods and their assets retain their own licenses.
