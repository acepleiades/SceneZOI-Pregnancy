# SceneZOI Pregnancy

[Download SceneZOI Pregnancy](https://github.com/acepleiades/SceneZOI-Pregnancy/releases/latest) ·
[Website and installation guide](https://acepleiades.github.io/SceneZOI-Pregnancy/)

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

## Install and play

1. Download the latest Windows versions of
   [SceneZOI Pregnancy](https://github.com/acepleiades/SceneZOI-Pregnancy/releases/latest),
   [SceneZOI](https://acepleiades.github.io/SceneZOI/),
   [Barrier Protection](https://acepleiades.github.io/SceneZOI-Barrier-Protection/)
   and the [HZoi player pack](https://www.patreon.com/skyrimaceanimations/posts/hzoi-public-174452155).
   Barrier Protection uses HZoi's attachment skeleton and materials even
   when another pack supplies the scenes.
2. With inZOI closed, extract the Pregnancy Windows ZIP into
   `Documents/inZOI/Mods` alongside the dependencies. Replace the old
   `SceneZOIPregnancy_77FD0233` folder when upgrading. Check that
   `mod_manifest.json` sits directly inside it. Relaunch inZOI and enable
   the mods in Mod Manager.
3. If the loaded save has never contained the Pregnancy journal, let the
   household finish loading and use **Save** or **Save As** once. That
   enables conception and emergency contraception in the current play
   session. You can keep playing without reloading. Use **Save As** to keep
   the original slot intact. [How the save journal activates](docs/development.md#first-save-and-upgrades)
4. Start from the [SceneZOI manual picker](https://github.com/acepleiades/SceneZOI/blob/main/docs/playing.md),
   or install the latest version of [HZoi Gameplay](https://acepleiades.github.io/HZoi-Gameplay/)
   for staged encounters started by the player or by autonomous Zois.
   Both HZoi Gameplay and mods that change AUTO are optional.

## What one encounter could feel like

Two uncommitted lovers have a strong Romance score and live together. At the
last lead-in to a staged encounter, one asks whether they can go without
protection. She is thinking about having a child. He hears a chance to be
closer and says yes. They start the coital scene without a barrier. To the
player it looks like one shared decision, with two different reasons.
She may have second thoughts afterward, even if the encounter ends without
a pregnancy.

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

**Suggest Having a Baby**, adoption, and medical conception remain available
through their native interactions. In SceneZOI, each Zoi's own Romance score,
or Family score for spouses, helps shape the conversation. An eligible
unplanned conception can happen even with a low relationship score.
[Native romance and conception study](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance.md#having-children)

### Autonomy and who decides

The **Barrier Protection** switch lets you take the initiative. A click
belongs to the Zoi you controlled at the time, even when the other Zoi
wears the condom. Switching it off during vaginal sex can draw an immediate
reaction. Switching it off during a protected non-vaginal action or an
explicit lead-in with an unambiguous pair can carry the question into that
pair's first vaginal scene if AUTO would restore protection and pregnancy
is still a concern. Protection is on during the review. Switching
it back on can cancel the pending review.
[Pair decisions in group scenes](docs/group-scenes.md)

Open the Zoi's **Autonomy Options** in inZOI. With **Autonomy** and
**Allow Pregnancy** enabled, the Zoi you're controlling can ask or respond
autonomously. A partner can ask autonomously even if the partner is a playable
member of the same household. If the Zoi you're controlling needs a player
answer, the question opens inZOI's native choice card. The card pauses play and shows
both Zois' portraits. A direct click on the Barrier Protection switch for
the pair starts a separate decision and invalidates the pending answer.

**Why didn't I get a popup?** An invitation starts the encounter. The
protection question can come later, and some encounters stay quiet.

| Settings at the start of the scene | What to expect if a Zoi wants to ask |
| --- | --- |
| Both Zois have **Autonomy** and **Allow Pregnancy** on | Both can decide. You can watch the exchange in speech bubbles. |
| Your partner has both on and you turn **Allow Pregnancy** off for the Zoi you control | When your partner asks, a choice card lets you answer. If another card is open, Pregnancy can wait up to a minute while the request still applies. |
| Neither Zoi can ask, or the only Zoi who needs a player answer is outside your control | No automatic question. You can still use the condom button for your own pair. |

If AUTO already leaves the pair unprotected for vaginal sex, the Zois
can skip the question and still risk pregnancy. An optional mod can also
[mark a pair as unable to conceive](#protection-policy-integration).

The mod can run a conversation before the first save. A conversation
alone doesn't guarantee a chance of pregnancy or a First Aid Kit option.

**Reporting a problem** — Play through the issue, wait a few seconds and
attach just `history.cfg` from the folder below. Include the approximate
time of the encounter and which Zoi you controlled.

    Documents\inZOI\Mods\InGame\SceneZOIPregnancy_77FD0233\pregnancy_runtime

The local history includes in-game IDs, scene IDs, relationship values,
decisions and pregnancy outcomes, including hidden rolls. Review it before
sharing. Keep the separate `pregnancy_journal` folder private.
The mod never uploads reports. [Reading a report](docs/development.md#investigate-a-missing-protection-prompt)

An automatic agreement requires both Zois to be eligible to decide and to allow
pregnancy. Pregnancy reads autonomy from before SceneZOI pauses ordinary
autonomy for the scene and checks native permissions again before applying
an agreement. A verified player choice can still carry risk. Who starts
the encounter and who makes the decision are recorded separately.

### Who qualifies

| Feature | What the mod checks |
| --- | --- |
| Protection conversation | Both Zois must be alive, have the game's `Adult` body age and pass the game's `IsLovable` relationship check in both directions. Body age and life stage are separate game values. A high Romance score alone doesn't trigger a request. |
| Chance of pregnancy | The pair must also qualify under inZOI's `CanPregnancy` rules. A full household, an existing pregnancy or a pending test can rule out an attempt even after a conversation. |
| First Aid Kit | The controlled Zoi must have an open window from an eligible finish, still qualify as the recipient and have no existing pregnancy. The other Zoi can be elsewhere. |

The retail build accepted the staged handoff both with a controlled
participant and with the pair in an inactive household. Starts without
verified provenance stay in observer mode for conception. Switching
control mid-scene does not change how the encounter began.
[Effective autonomy resolver](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2autonomyoptionmanager/) ·
[Native pregnancy condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/) ·
[Retail handoff checks](docs/development.md#staged-autonomous-conception)

## Why a Zoi might ask

The mod scores **each Zoi's motives** from existing traits, characteristics,
ambition, mood, relationship, and the current encounter. The speech bubble
can express the leading motive. The reply can come from a different motive.

- **Want a child now.** An active Parenting ambition step and a strong
  relationship can make the idea feel timely. Low familiarity makes this
  less common.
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
An explicit refusal ends automatic requests for that pair in the encounter.
High Romance or a pregnancy-related goal does not stand in for an answer.
Traits shape the decision and the reaction. The probability for a given
eligible finish is configured separately.
[Native traits and characteristics](https://playinzoi.com/en/guide/cheats) ·
[Native ambitions](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2ambitioncomponent/) ·
[Exact scores and examples](docs/gameplay-and-algorithms.md#native-personality-inputs-and-decision-rules)

## When the conversation happens

- **HZoi Gameplay with Auto Mode on.** A pair can discuss protection
  during vaginal sex while the condom is on. This usually happens in
  stages three and four. Stage two also allows a request during an
  explicit lead-in with an identified pair and protection still off,
  provided AUTO would turn it on for vaginal sex.
  If the pair agrees, the decision can apply as soon as a supported
  action starts.
- **SceneZOI manual picker.** While you're watching the pair, the mod
  checks the wearer's excitement during vaginal sex with protection on.
  The three opportunities are below 45%, from 45% to just under 75%,
  and at 75% or higher.
- **A change in the moment.** A pair can have up to three approaches
  per session. After hesitation, another approach needs a later stage
  or excitement range and at least four seconds of active playback.
  A firm no ends automatic requests for that pair. Some refusals
  provoke a walkout.
- **Afterward.** A Zoi's moodlets and Relationship Log can reflect excitement,
  disappointment, or second thoughts about the decision. Regret can arrive
  after the encounter even if it never produced an eligible finish.

**Two different Auto settings matter.** Barrier Protection's **AUTO**
lets the mod suggest changes. A manual choice for the pair takes
precedence. HZoi Gameplay's **Auto Mode** lets the staged encounter
advance and open new automatic requests. Turning that mode off still
lets you navigate manually and review an earlier OFF choice when the
same pair enters a vaginal scene. A conversation can happen without
a qualifying finish, and a qualifying finish can happen without a popup.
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
the other. The current release can make small Romance or Family changes
after a significant exchange. A respectful refusal can sting if the suggestion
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

Once a Zoi learns she's pregnant, Pregnancy recommends **OFF for vaginal
sex** with each partner for the rest of the session. Other activities keep
their usual settings. A higher-priority rule from an optional STI mod
could keep protection on. Your manual choice or the pair's explicit
agreement takes precedence over AUTO. A direct change can still prompt
a reaction about protection. inZOI handles testing and sharing the news.

Other mods can change what happens for a specific Zoi or pair.

- **Temporary change in behavior.** AUTO can leave protection off without
  a conversation. Each eligible unprotected finish still carries the usual
  10% chance and can open a First Aid Kit window.
- **Unable to conceive together.** If a mod marks the pair as infertile,
  Pregnancy skips the conversation, the roll and any new First Aid Kit
  window for that pair, even after a manual change. Existing windows and
  inZOI's own family planning options keep their usual rules.

Update SceneZOI and Barrier Protection together to use these rules.
Older combinations that support pair defaults apply the known pregnancy
setting to all supported activities with that partner.
[Integration details](docs/development.md#automatic-protection-rules)

[Participant policy API](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#participant-action-policies) ·
[Bound controls and task holds](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md) ·
[Barrier Protection integration](https://github.com/acepleiades/SceneZOI-Barrier-Protection#integration)

## Which events can start a pregnancy

1. **Identify the finish.** Subscribe to `task_completed` across sessions.
   When `excitement` reports an `orgasm` during a playing loop, use
   `Client.actions(event, participant_id)` to find the active
   `vaginal_sex` action whose actor is the completing male Zoi and whose
   target is the receiving Zoi. The performer field describes movement.
   Repeated actions for the same pair count once. The mod skips a finish
   with multiple vaginal targets or a concurrent anal action from the
   same actor. The standard action and task supply the finish for any pack.
2. **Read protection at that moment.** Use the actor's row under
   `event.participant_policies["barrier_protection.external"].participants`.
   `on == true` skips the roll. `on == false` may qualify. A missing row is
   unknown and skips the roll. A skeleton mismatch can leave the original
   mesh in place with the wearer still protected in the event. An animation
   route change or later `get_session` may already describe a different
   moment. An accepted decision in a staged HZoi Gameplay encounter uses
   the matching committed OFF receipt for that pair. For an AUTO rule,
   the mod checks the exact partner and vaginal action. An NPC invitation
   through HZoi Gameplay also requires both Zois' Autonomy and Allow
   Pregnancy for that automatic outcome. A qualifying finish can occur
   in the foreground or offscreen.
3. **Record one decision.** The observer deduplicates task completions
   by host instance, session, actor, task and completion index. The journal
   stores the result by instance, session, actor, recipient and completion
   index after the native eligibility check. The save-scoped journal preserves
   the original draw and deadline. Repeated notifications and reload use
   that record. The event snapshot is the evidence for a qualifying finish.
4. **Hand off after cleanup.** Revalidate both native entities, compatible
   physical capabilities, household capacity, and current pregnancy state.
   The current native condition expects a physical female/male pair. Use
   the game's pair check and the adult eligibility rule for this mod.
   A native pregnancy that began meanwhile takes priority. After clean
   scene exit, the First Aid Kit action is available during the remaining
   emergency contraception window. Once the window ends, the mod checks
   the original draw and the dose record. A passing attempt needs a
   claim acknowledged by the current save's journal before the native
   handoff. The mod rechecks eligibility and applicable native autonomy,
   then confirms pregnancy state and genetic parentage. Saving during the
   claim cancels the pending handoff. A restored claim is a receipt.

The retail prototype used native `Prepare` to stage the genetic partner
and the stock `PregnancyTest_Success` buff to start the hidden test stage.
Retail tests verified the genetic partner, the native toilet test,
progression, and reload. The journal serves the simulation. Player-facing
memories live in the native Relationship Log.
[Development results](docs/development.md#native-handoff-checkpoint) ·
[SceneZOI completion and cleanup](https://github.com/acepleiades/SceneZOI/blob/main/docs/gameplay-mod-ideas.md#identify-the-right-completion) ·
[Bio component and pregnancy readback](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2biocomponent/) ·
[Native pregnancy commands](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-pregnancy/)

## Use the game's presentation where it works

Use the toilet's stock pregnancy test to discover a pregnancy. inZOI handles
the result, the availability of **Share News of Your Pregnancy**, partner
reactions, and pregnancy Milestones.

| Feature | What players see | Source |
| --- | --- | --- |
| **Moodlets** | A hesitant Zoi may have **Second Thoughts** if the pair actually went without protection. Taking emergency contraception can prompt a separate reaction. | [Moodlet and relationship effects](workspace/lua/B2/SceneZOIPregnancy/Consequences.lua) · [Native effects](workspace/lua/B2/SceneZOIPregnancy/NativeConsequences.lua) |
| **Speech** | Questions and replies appear in sequence. The visible conversation holds excitement progress so the scene can wait for the answer. | [Pregnancy's speech queue integration](workspace/lua/B2/SceneZOIPregnancy/SessionSpeech.lua) · [SceneZOI conversation guide](https://github.com/acepleiades/SceneZOI/blob/main/docs/session-speech.md) |
| **Memories** | Open **Relationships**, select the partner's profile and choose **Relationship Log**. The pair can remember what happened from different perspectives. | [Aftermath and Relationship Log](workspace/lua/B2/SceneZOIPregnancy/Aftermath.lua) · [Native records](workspace/lua/B2/SceneZOIPregnancy/NativeStory.lua) |

HZoi Gameplay also uses native reactions and submits its witness dialogue
to the same SceneZOI speech queue. [HZoi Gameplay's witness implementation](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/gameplay-authoring.md#witness-conversations)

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
First Aid Kits after a clean scene exit. Control the Zoi who could become
pregnant and keep that Zoi selected until the action completes. Switching
Zois refreshes the option for the newly controlled Zoi. A queued or
interrupted action doesn't count. Finish the action within **12 in-game
hours** of the qualifying finish. The kit's stock actions
remain available under their usual conditions. The action is available
regardless of the hidden draw. A completed dose covers all of that Zoi's
earlier eligible encounters whose windows are still open. A later encounter
has its own deadline and draw. You can save as soon as scene Exit finishes.
Reloading gives the Zoi the time that was left on the original window.
You can also save as soon as the kit action finishes and reload with the dose
still counted.

**Missing kit option?** Check that you saved once with the mod enabled
and that you still control the eligible Zoi. The mod needs to detect both
kit types in the game's interaction data. If that check has never passed
by the time of the finish, the mod can resolve the pregnancy chance at
scene exit without a 12-hour window. [How to check the log](docs/development.md#eligibility-and-first-aid-kit-checks)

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
and the asking partner's localized question. **Let’s go without it.** plays the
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

Pregnancy submits these exchanges to SceneZOI's shared speech queue at
priority 100. HZoi Gameplay's witness exchanges can wait behind them.
The queue keeps bubbles from both mods from overlapping.
[How SceneZOI queues conversations](https://github.com/acepleiades/SceneZOI/blob/main/docs/session-speech.md)

A visible exchange holds the scene's active excitement tasks until the
last line has had its reading time. Longer lines stay up longer. A short
gap separates the speakers. A scene change, control switch, or Exit clears
an interrupted exchange and releases its hold.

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
reassurance can affect native Romance, or Family for spouses. An eligible
unprotected finish can start an ordinary inZOI pregnancy once the scene
has ended cleanly and the emergency contraception window has closed.
[Development results and supported scenes](docs/development.md#first-playable-handoff-and-conversation-outcomes) · [Native protection dialogue and memories](docs/development.md#native-protection-dialogue-and-memories)

## Develop and verify

Fork the repository to try different pregnancy rules, or open a pull
request if you want to improve this implementation. The add-on is a
working example of pair-scoped protection, shared speech, native choices,
and save-scoped gameplay. [Where to change the rules and run tests](docs/development.md#current-implementation) ·
[Design and tuning ideas](docs/gameplay-and-algorithms.md) ·
[Group scenes and pack authors](docs/group-scenes.md)

1. **Prove the native handoff.** Use disposable saves and forced test outcomes
   to confirm the intended parentage, native test discovery, continued
   pregnancy, and reload. Verify a full household, an existing hidden
   pregnancy, duplicate events, a save fork, and a cleanup or transport
   failure. Test ordinary Exit with an acknowledged claim and Save
   interrupting the same Exit path while its claim awaits acknowledgement.
   Check native and add-on autonomy in the reported roommate case and in
   an inactive household.
2. **Check the finish and aftermath.** Test a protected finish, an eligible
   unprotected finish, a hesitant agreement without a finish, and a
   resolved refusal. Include a skeleton mismatch and a shared wearer who
   changes partners or has multiple possible targets at the finish.
3. **Check autonomy and staged timing.** Test an HZoi Gameplay lead-in,
   a late request, the three-approach limit, a firm refusal, a manual
   override, an offscreen start, switching control, and changing native
   permission mid-session. Check the first vaginal entry after a lead-in
   OFF click with AUTO set to restore protection, with a temporary OFF
   rule, and with an infertility flag. Only the first case needs a review.
4. **Verify the First Aid Kit option.** Check one dose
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
