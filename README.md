# SceneZOI Pregnancy

[Download SceneZOI Pregnancy 1.0.0](https://github.com/acepleiades/SceneZOI-Pregnancy/releases/tag/v1.0.0)

[Gameplay ideas and concrete Lua algorithms](docs/gameplay-and-algorithms.md)

[Development checkpoint and test instructions](docs/development.md)

[Conversation playtests, group scenes and pack author instructions](docs/group-scenes.md)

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

- **Required.** Install SceneZOI 1.9.0 or newer, Barrier Protection 1.1.0
  or newer, and HZoi. HZoi supplies Barrier Protection's attachment assets
  and includes standing, bed, and sofa scenes with the directed
  `vaginal_sex` action and an excitement task. Extract the Pregnancy ZIP
  into `Documents/inZOI/Mods` alongside these dependencies and restart inZOI.
  [SceneZOI](https://github.com/acepleiades/SceneZOI/releases/tag/v1.9.0) ·
  [Barrier Protection](https://github.com/acepleiades/SceneZOI-Barrier-Protection/releases/tag/v1.1.0) ·
  [HZoi](https://www.patreon.com/skyrimaceanimations/posts/hzoi-public-174452155)
- **Optional.** HZoi Gameplay is an example of a launcher that fits intimate
  encounters into the ordinary lives of the Zois. A compatible HZoi Gameplay
  build reports who started the encounter and provides stages for protection
  conversations. You can also start scenes directly from the SceneZOI picker.
  Vanilla Suggest Having a Baby, adoption, and medical conception keep their
  native interactions.
  [HZoi Gameplay encounter design](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/encounter-design.md)
- **Relationships inform the desire.** A Zoi can want a child with a partner
  outside marriage, and a committed partner can be unsure. The native
  interaction study gives context for willingness to bring up children.
  Read each Zoi's own Romance or Family score as one influence. An
  otherwise eligible unplanned conception can happen at a low score.
  [Native romance and conception study](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance.md#having-children)

### Autonomy and who decides

The **Barrier Protection** switch lets you take the initiative. Switching it
off is a choice by the Zoi you controlled at the click, even when the other
Zoi wears it. The partner reacts according to their own personality and how
they feel about the relationship. Switching protection back on can end the
exchange.

Open the Zoi's **Autonomy Options** in inZOI. With **Autonomy** and
**Allow Pregnancy** enabled, the Zoi you're controlling can ask or respond
autonomously. If the controlled Zoi needs a player answer, an eligible NPC's
question opens inZOI's native choice card. The card pauses play and shows
both Zois' portraits. A direct click on the Barrier Protection switch
starts a separate decision and invalidates any pending answer.

Automatic removal requires both Zois to be eligible to decide and to allow
pregnancy. Pregnancy reads autonomy from before SceneZOI pauses ordinary
autonomy for the scene and checks native permissions again before applying
an agreement. A verified player choice can still carry risk. Who starts
the encounter and who makes the decision are recorded separately.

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

The current build derives the desire for a child from a Zoi's active
native Parenting ambition and directed closeness. Standing intentions such
as **Avoiding**, **Open to it**, or **Trying** are a separate design idea.
A Zoi can agree in a charged moment and later regret taking the chance.
An explicit refusal ends automatic requests for that encounter.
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
chooses when to talk. Exposure is evaluated when the male Zoi's
excitement task reports an orgasm during that directed vaginal action.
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

### Protection policy integration

Barrier Protection owns its policy and lets Pregnancy request scoped
changes through SceneZOI's `set_participant_policy`. Pregnancy sends the
session, revision, wearer, partner, expected state, and unique request ID.
It checks the committed pair and receipt before treating the agreement
as active. A pending mesh swap or optimistic button repaint has no
authority over the simulated state.

SceneZOI applies each agreement when preparing a node with a matching
Barrier Protection action, including fellatio. If one wearer has concurrent
actions with an uncovered partner, the wearer's attachment follows AUTO.
Each agreement lasts until session end or a direct change to the wearer's
Barrier Protection controls. Excitement progression pauses while a visible
exchange plays, and normal SceneZOI cleanup handles a requested stop.

After a native pregnancy becomes visible to the pregnant Zoi, Pregnancy
quietly defaults protection to OFF between that Zoi and each partner for the
session on hosts with pair policy defaults. The existing Barrier Protection
switch and explicit add-on decisions take precedence. A manual conversation
can still respond to the switch and uses lines about protection. The
game's pregnancy test and sharing interactions handle discovery.

[Participant policy API](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#participant-action-policies) ·
[Bound controls and task holds](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md) ·
[Barrier Protection integration](https://github.com/acepleiades/SceneZOI-Barrier-Protection/blob/v1.0.0/README.md#integration)

## Which events can start a pregnancy

1. **Identify the finish.** Subscribe to `task_completed` across sessions.
   When `excitement` reports an `orgasm` during a playing loop, use
   `Client.actions(event, participant_id)` to find the active
   `vaginal_sex` action whose actor is the completing male Zoi and whose
   target is the receiving Zoi. The performer field describes movement.
   The standard action and task supply the finish for any content pack.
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
   confirmed agreement for that exact pair and action. A qualifying finish
   can occur in the foreground or offscreen.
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
   Builds with the First Aid Kit action open the emergency contraception window after
   clean scene exit and settle the attempt when its deadline arrives.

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

Use the toilet's stock pregnancy test to discover a pregnancy. Until the
test reveals the result, the pregnancy stays hidden and the game's
**Share News of Your Pregnancy** action stays unavailable. After discovery,
the pregnant Zoi can use that action to tell their partner. An eligible
spouse uses the native partner conversation. An unmarried partner can use
the native friend conversation when the pregnant Zoi's Friendship toward
them is at least 1.

SceneZOI Pregnancy confirms discovery from the native test and confirms
partner disclosure after that specific Zoi receives the news. The game's
own results, reactions, and Milestones carry the rest of the story.

| Feature | How it could play | ModKit route and evidence |
| --- | --- | --- |
| **Moodlets** | *Glad We Talked*, *Second Thoughts*, or *Not What I Planned*. Use them when a choice lands or when the Zoi learns an outcome. An anxious moodlet after a decision expresses uncertainty. | HZoi Gameplay already uses `FB2BuffComponent:AddBuff` and authored moodlets. This is the first presentation layer to build. [Buff API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2buffcomponent/) · [Existing HZoi usage](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/WitnessNative.lua) |
| **Speech** | Hear the question and then the partner's answer in separate native bubbles. | Authored `AddSpeechBubble` lines display in Scene Mode. In a visible exchange, excitement progression pauses until the lines finish. [Speech bubbles](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addspeechbubble/) |
| **Memories** | See what the pair decided in their relationship history. A Zoi's second thoughts belong to their own history. | Open **Relationships**, select the partner's profile and choose **Relationship Log**. The log keeps the specific partner and can record different encounters over time. [Relationship record API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2relationshipcomponent/) |

New urges are out of scope. The native presentation for a new urge and the
urge shelf are unavailable through the Lua surfaces we can use here. There
is enough room for expression in ordinary interactions, moodlets, speech,
and memories. HZoi Gameplay could use the same presentation
patterns later, with its own encounter facts and without requiring Pregnancy.

## Time, discovery, and emergency contraception

Read the inZOI simulation clock for deadlines. At the default **48-minute
day**, treat each day as a large slice of a Zoi's life, roughly a year for
pacing. Aging, day length, and fast-forward can differ by save. Keep
negotiation short enough to fit the encounter and use in-game hours for
follow-up opportunities. Pause and time outside a running save should leave
them unchanged. Save and reload must preserve the same deadline and draw.
Keep discovery private through fast-forward and household switches.
Keep pregnancy duration and testing on the game's own schedule.
[Default day length](https://playinzoi.com/en/news/9309) ·
[B2 simulation clock](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2timemanager/)

**Take Emergency Contraception** appears on the countertop and wall-mounted
First Aid Kits for a controlled adult Zoi with an eligible exposure. Finish the
action within **12 in-game hours** of the encounter. The kit's stock actions
remain available under their usual conditions. The action is available
regardless of the hidden draw. A completed dose covers all of that Zoi's
earlier eligible encounters whose windows are still open. A later encounter
has its own deadline and draw. You can save as soon as scene Exit finishes.
Reloading gives the Zoi the time that was left on the original window.
You can also save as soon as the kit action finishes and reload with the dose
still counted.

In this mod, a dose taken on time **prevents pregnancy from those encounters**.
Without a dose, each eligible finish has a **10% chance** of starting a pregnancy.
The Zoi who took the dose can privately feel relief, regret or mixed feelings
depending on their traits, active Parenting ambition and mood. A Zoi can also
move on without a moodlet. If inZOI has already started a pregnancy,
including its hidden test stage, the kit option closes and the pregnancy
continues through the game's usual stages.
[Vanilla First Aid Kit](https://playinzoi.com/en/news/11172) ·
[Emergency contraception and established pregnancy](https://www.who.int/news-room/fact-sheets/detail/emergency-contraception)

## Protection conversations

In a qualifying encounter, an autonomous Zoi can ask about removing
protection. The partner's traits, relationship, mood and excitement shape
their reply. A later beat can reopen a hesitation within the three-approach
limit. A firm refusal ends automatic requests. A fully autonomous
agreement is rechecked against the current scene and policy before it can
change protection. Changing scene, control, or protection can cancel the
pending agreement.

Unmarried partners use their own directed Romance scores. Sweethearts and
fiancés with sufficient closeness get one point toward the closeness motive
and any eligible Parenting motive. Spouses get the same commitment effect
and use directed Family for closeness and relationship changes.

The conversation should sound like these two Zois in this moment.
Write the opening as a question, a confession, or a declaration of what
the speaker wants. A declaration still needs the other Zoi's answer before
autonomous removal. Use the responder's own temperament for an emphatic
yes, an uneasy yes, a pause, or a firm no. After a refusal, a third line
can accept staying protected or signal an angry exit. When a controlled Zoi
needs a player answer, the game pauses and the native card shows both Zois
and the NPC's localized question. **Let’s go without it.** plays the
controlled Zoi's reply, then authorizes protection OFF for that pair. A
lead-in agreement can take effect during later oral or coital activity
between those Zois. Other partners keep their own policy. Choosing
**Let’s keep it on.** or letting the countdown expire preserves the
existing protection policy. The controlled Zoi's personality shapes the
refusal and the partner reacts. Dismissing the
prompt or changing scenes cancels the pending choice. A new approach
follows a spoken hesitation and a genuinely new opportunity.

An affirmative answer can make a later eligible finish qualify as a
player-authorized conception decision, including in an encounter an NPC
started. The encounter still records who originally started it.

Determine free will from the game's settings while accounting for
SceneZOI's temporary autonomy lock. The lock keeps ordinary interactions
from interrupting playback. Use the permission recorded before that lock
and recheck native permissions before applying an agreement.

On a SceneZOI host with `session_speech`, submit the whole decision at priority 100. Witness reactions and passing remarks wait their turn. On an older host, use the local sequence.

Treat dialogue as an ordered list of speakers and lines. While the exchange
is visible, suspend excitement progress and completion for both participants
until the final line has had its reading time. Each bubble gets time to
fade in and time to read the sentence. Longer lines stay up longer.
Clear one speaker's bubble and leave a short gap before showing the reply. A scene
change, control switch, or Exit clears an interrupted exchange and releases
its hold.

Speech bubbles, native choices, and Relationship Log entries are localized
in all 15 supported game languages.

Write the decision plainly in the pair's **Relationship Log**, including
that they used or removed a condom. When the speaker shared a reason,
record that reason from each Zoi's perspective. A manual choice can be
recorded with the other Zoi's stated reaction and without guessing why
the player made it. A Zoi's second thoughts belong to their side of
the history. A mutual decision to try for a child has its own record.
Leave the entry's styling and new-event indicator to inZOI. The game
awards its own pregnancy milestones when a Zoi learns the news.

After the encounter, some Zois can have second thoughts about a decision
they actually carried out. A significant shared refusal or appreciated
reassurance can affect native Romance. An eligible unprotected vaginal
finish can start an ordinary inZOI pregnancy after a passing draw and
clean scene Exit. On an existing save, save once with Pregnancy enabled
so the game can collect the journal that authorizes the handoff.
[Development results and supported scenes](docs/development.md#first-playable-handoff-and-conversation-outcomes) · [Native protection dialogue and memories](docs/development.md#native-protection-dialogue-and-memories)

## Build and verify in this order

1. **Prove the native handoff.** Use disposable saves and forced test outcomes
   to confirm the intended parentage, native test discovery, continued
   pregnancy, and reload. Verify a full household, an existing hidden
   pregnancy, duplicate events, a save fork, and a cleanup or transport
   failure. Test ordinary Exit with an acknowledged claim and Save
   interrupting the same Exit path while its claim awaits acknowledgement.
   Check native and add-on autonomy in the reported roommate case and in
   an inactive household.
2. **Build the first playable loop.** Support the standard coital
   completion, committed protection, and one roll. Add in-scene requests, a small set
   of distinct motives, delayed regret, and bounded relationship changes.
   Test a protected encounter that still matters, a hesitant yes that
   leads to regret without a finish, an unwanted pregnancy, and a warmly
   resolved refusal. Test skeleton mismatch and multi-Zoi decisions.
3. **Prove autonomy and staged timing.** Prototype the barrier-owner bridge
   and a confirmed decision in an HZoi Gameplay lead-in. Test a late
   request, the three-approach limit, firm refusal, manual override with
   native autonomy enabled, an offscreen start in the roommate household,
   a switch of control, and a native permission change mid-session. Verify
   memory visibility after the native presentation works.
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
