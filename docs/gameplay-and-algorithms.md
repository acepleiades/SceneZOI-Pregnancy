# SceneZOI Pregnancy gameplay and algorithms

This design notebook accompanies the [SceneZOI Pregnancy README](../README.md).
The numbered tables preserve the original gameplay ideas and describe
possible algorithms for implementing or extending them. Use the release
summary and the linked source when a rule matters to compatibility.

In group scenes, track each conversation and its outcome by session, wearer and recipient. Attribute an answer to the participant who spoke or used the switch. A partner change can start a separate conversation. An angry departure can stop the whole session and give the two partners distinct Relationship Log entries. The panel names the Zoi who ended the encounter and explains the decision. [Group scenes and content pack support](group-scenes.md)

SceneZOI Pregnancy handles conception during adult encounters. inZOI owns the
pregnancy itself, including testing, progression, birth, genetics, and the
family tree. The release requires SceneZOI, Barrier Protection, and HZoi.
The qualifying action and task can also come from other content packs.
HZoi Gameplay adds an optional way to start encounters. At the default
48-minute day, a day is roughly a year
for story pacing. Use in-game hours for follow-ups and leave the native
pregnancy clock to inZOI. [SceneZOI gameplay ideas](https://github.com/acepleiades/SceneZOI/blob/main/docs/gameplay-mod-ideas.md#how-would-you-create-a-pregnancy-mod-for-scenezoi) · [Default day length](https://playinzoi.com/en/news/9309)

## What the release implements

| Area | Released behavior and code |
| --- | --- |
| Launch and finish | The manual SceneZOI picker and annotated HZoi Gameplay invitations qualify for conception. Other launchers need an explicit integration. A completing actor must have one unambiguous directed vaginal target. The mod reads the committed protection snapshot from the same `task_completed` event. [Launch recognition](../workspace/lua/B2/SceneZOIPregnancy/SceneTrust.lua) · [Finish observer](../workspace/lua/B2/SceneZOIPregnancy/Observer.lua) |
| Motives and answers | Native traits, mood, Parenting ambition, Romance or Family, and excitement shape requests and reactions. Native Autonomy and Allow Pregnancy determine who can answer automatically. A controlled Zoi can answer a native choice card. Standing intentions are a design option for a fork. [Profile inputs](../workspace/lua/B2/SceneZOIPregnancy/ConversationProfiles.lua) · [Conversation scores](../workspace/lua/B2/SceneZOIPregnancy/Conversation.lua) · [Player prompt](../workspace/lua/B2/SceneZOIPregnancy/PlayerPrompt.lua) |
| Protection changes | Barrier Protection owns the state. Pregnancy requests an approved change for the exact pair through delegated policy access and confirms the receipt. Removing protection during a protected non-vaginal action or an unambiguous lead-in can trigger a review at first vaginal entry if AUTO would restore protection and pregnancy is still a concern. [Automatic rules and infertility](development.md#automatic-protection-rules) · [Staged decisions](../workspace/lua/B2/SceneZOIPregnancy/StagedProtection.lua) · [Lead-in review](../workspace/lua/B2/SceneZOIPregnancy/NonCoitalProtection.lua) |
| AUTO rules | After a Zoi learns she's pregnant, Pregnancy recommends OFF for vaginal sex with each partner. A stronger STI recommendation can keep protection on. Explicit choices take precedence. An optional mod can turn protection off without a conversation and still allow conception. The infertility flag skips the conversation, draw and new First Aid Kit window for that pair, regardless of the switch. [Rule registration](development.md#automatic-protection-rules) · [Finish checks](development.md#read-the-finish) |
| Conception and prevention | An eligible finish gets one 10% draw. With kit support confirmed, a clean exit opens the First Aid Kit option for the controlled recipient until 12 in-game hours after the finish. Switching Zois refreshes availability. A completed dose covers that recipient's open windows. Native handoff checks the saved claim and revalidates the pair. [Eligibility and kit checks](development.md#eligibility-and-first-aid-kit-checks) · [First save setup](development.md#first-save-and-upgrades) |
| Presentation and effects | Shared speech plays in order with a task hold, and a walkout can send a localized reason to SceneZOI. The Relationship Log, some moodlets, and small Romance or Family changes reflect significant exchanges. Private follow-up conversations, standing preferences, and a later Friendship reward remain design ideas. The game handles pregnancy tests and sharing the news. [Speech bridge](../workspace/lua/B2/SceneZOIPregnancy/SessionSpeech.lua) · [Aftermath](../workspace/lua/B2/SceneZOIPregnancy/Aftermath.lua) · [Walkouts](group-scenes.md#when-a-zoi-ends-the-encounter) |

## Gameplay ideas

| Idea | How it plays |
| --- | --- |
| **01 · Let playable encounters matter** | Play or observe a manual SceneZOI encounter or an HZoi Gameplay encounter. The pregnancy mod adds decisions and consequences inside those encounters. Native family-planning interactions stay available. |
| **02 · Make a decision during the lead-in** | A staged encounter can start with one Zoi already wanting to go without protection. One partner might be thinking about a child and the other about closeness. Show the decision late in the lead-in or reveal it in a brief opening exchange. When both agree and the switch is confirmed, they can start the coital scene unprotected. |
| **03 · Give each Zoi an intention and a reason** | The current mod uses native profiles. An optional extension could also add a standing preference for each partner, such as Avoiding, Open to it, or Trying. In the moment a Zoi may want a child, prefer the sensation, enjoy the risk, seek closeness, or get carried away. A partner can say yes for a different reason. |
| **04 · Make manual direction matter** | The existing Barrier Protection switch expresses the controlled Zoi's decision. The partner can welcome the decision, hesitate, or say they wanted protection, depending on how they see the relationship. |
| **05 · React when the scene changes the context** | Entering a scene without protection can be the result of an earlier agreement, an automatic policy change, or player direction. An opening exchange can reveal a prior agreement. A worried Zoi might raise the subject even if neither touched the switch. |
| **06 · Ask to use protection** | A future extension could let either Zoi reopen the subject when an unprotected scene starts or after second thoughts. Players can restore protection through the existing switch. An earlier OFF click can prompt a review when the same pair enters a vaginal loop. |
| **07 · Ask to remove protection** | Either partner can make the request. One exchange can be about conceiving, another about sensation or a rush of risk. A Zoi who said let me think early may give a hesitant yes later when the scene gets more intense. A deliberate yes can still feel like a mistake afterward. |
| **08 · Let the answer change the scene** | A yes can be firm or hesitant. A no or a withdrawal can lead to protection, a change of activity, or stopping. The partners can leave warmly, annoyed, embarrassed, or relieved. |
| **09 · Respect autonomy and player direction** | Zois can ask and answer autonomously when their native Autonomy and Allow Pregnancy settings permit it. If the controlled Zoi needs a player answer, the partner can ask through the game's pausing relationship choice card. Both Zois can belong to the playable household. |
| **10 · Use the opening and final stages** | An opening line can establish what both want at the start. A late question can feel like a departure from the plan. A staged session gives recognisable opportunities for these beats. A manual session can use first coital entry and rising excitement. Most scenes need little or no dialogue. |
| **11 · Make the actual finish matter** | A pregnancy attempt can follow the male Zoi's climax while the directed vaginal action is active. Switching to a non-coital activity before finishing or stopping early can still produce a story about a decision. In a multi-Zoi scene, the directed action identifies the Zois who could become genetic parents. |
| **12 · Follow committed protection** | Protection that the game has committed for the actor at the finish prevents a roll. This still works when an incompatible skeleton leaves the original attachment visible. A quick toggle while the appearance updates resolves according to the committed state at that instant. |
| **13 · Allow planned and unplanned conception** | A mutual decision to conceive can come from a moment inside a scene. An equally deliberate decision made for sensation or closeness can lead to surprise. The same pregnancy can be wanted by one Zoi and unwanted by the other. |
| **14 · Let inZOI take over** | Once the scene restores the Zois and settles its outcome, native gameplay handles the pregnancy. A pregnancy the game already started keeps its own history and parentage. A scene involving several possible partners can start at most one pregnancy for a given Zoi. |
| **15 · Make discovery its own moment** | The receiving Zoi learns through the native pregnancy-test flow. The encounter can end with uncertainty and the household can carry on while the player follows the story. The other partner learns through a separate disclosure. |
| **16 · Let a Zoi regret a real choice** | A Zoi can feel pleased or thrilled in the moment and anxious or angry with themself afterward. Their partner may feel relief or interpret the choice as a new level of commitment. Regret and disappointment can come after a protected encounter or after an encounter that never produced a pregnancy roll. |
| **17 · Leave space for the aftermath** | inZOI handles sharing the pregnancy news. A future mod could add a private follow-up about the earlier protection decision, what each Zoi expected, or an ongoing worry. Uncommitted partners can still matter to each other's stories. |
| **18 · Let the Zois speak during the scene** | Short speech bubbles at the opening or near the final stage can show who made the request and how the other Zoi replied. A later thought belongs to the Zoi experiencing it and can contradict what they said earlier. |
| **20 · Remember choices that changed something** | A late change of mind, a particularly difficult discussion, or a disclosure can matter enough to remember. Use native pregnancy and birth milestones for the rest of the story. |
| **21 · Fit the scale of a life-sim day** | Decisions stay brief enough for the encounter. Later opportunities use in-game hours so an ordinary day can take the household from a decision to a follow-up. Players can pause, sleep, speed through a day, or watch another household without losing a private conversation. |
| **22 · Give the First Aid Kit a new use** | **Take Emergency Contraception** is available to a controlled adult Zoi with a recent qualifying exposure. Use the familiar wall or countertop kit and finish the action within the 12 in-game hour window. |
| **23 · Resolve prevention before pregnancy** | Finishing the medicine in time guarantees that the encounters it covers cannot start a pregnancy. What stays with a Zoi is how they felt about taking it. Someone working toward parenthood might picture the life they could have had. Someone cautious might finally breathe easily. A later encounter carries its own risk. |
| **24 · Share techniques with HZoi Gameplay** | HZoi Gameplay launches and stages encounters and submits its witness dialogue to the same SceneZOI speech queue. Both mods read native character data. Either can supply different dialogue and reactions under its own rules. |
| **25 · Let a conversation change the relationship** | A meaningful refusal can sting. A well-received reassurance can bring a pair closer. The release applies a small change to Romance, or to Family for spouses. A separate platonic follow-up could use Friendship in a future mod. |
| **26 · Let offscreen choices surface naturally** | Autonomous Zois can make these decisions out of view. The player may later take control of one of them and see inZOI's pregnancy indicator, as in the five-roommate save. The game can keep the story private until the Zoi who knows chooses to tell someone. |

## Implementation conventions

**Engine inputs, mod state, and tuning.** Identifiers from the game and
SceneZOI are written as code. Fields such as `intention`, `decisionId`, and
`exposedAt` are design notation. Numerical examples describe the proposed
tuning. The release constants and behavior live in the linked source.

**Event identity.** Resolve SceneZOI participant IDs by setting an
`inzoi.FB1EntityId().Value` from the numeric ID and passing that entity ID to
`inzoi.getB2Manager("FB2EntityManager"):FindCharacter(id)`. Reacquire native
objects immediately before a side effect. Keep the host instance from the
SDK callback together with the session ID. Use a tested save-branch
identity to scope persistent records, pair intentions, and idempotency
keys. The development observer may keep these in memory. Persistent mutation
requires proof across save, reload, Save As, and rollback. Mod settings
stored outside the save are suitable for preferences such as odds and
opt-in switches. [HZoi native lookup example](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/EncounterConsequences.lua) · [SceneZOI SDK events](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#events-and-ownership)

**Adult eligibility.** Compare `GetBodyAgeType()` with
`inzoi.EB1BodyAgeType.Adult`. An individual check, such as First Aid Kit
eligibility, uses the receiving Zoi's body age. A conversation or conception
attempt also checks the native `IsLovable` condition in both directions.
Conception still requires the native `CanPregnancy` condition. A conversation
can take place even if that condition would fail. An existing window uses
the recipient's own eligibility and the deadline when checking the kit.
Pack role labels such as `male` and `female` identify animation bindings.
[Native checks](../workspace/lua/B2/SceneZOIPregnancy/NativePregnancy.lua)

**Direction.** `intention[A][B]` is A's intention with B. `Romance(A,B)` is
the value read from A's Relationship component targeting B. A perception
or reply is attached to the Zoi experiencing it and a specific
decision or disclosure. Current possession only describes who the player
controls now. It does not establish how a session began.

**Evidence.** The release uses the public SceneZOI event API, Barrier
Protection's delegated policy, and native UI and moodlets. Historical
log-only and later retail checkpoints are documented separately from
the proposed extensions. [Retail and offline verification](development.md)

## Native personality inputs and decision rules

This section preserves the broader tuning design, including optional
standing intentions, venue privacy, and future follow-ups. The release's
profile reader and model are linked in the [release summary](#what-the-release-implements).

Read a fresh snapshot for each proposal or discovery. Freeze the inputs
when a decision is made. Missing native data stays unknown. One
character's score cannot answer for the other character.

- **Traits and characteristics.** Use
  `zoi:GetComponent(inzoi.EB2ComponentType.Trait):HasTrait(id)`. The native
  IDs for Rulebreaker, Recluse, Sentinel, Charmer, and Visionary are
  `Cooperator`, `Helper`, `Risk-averse`, `Romantic`, and `Artist`.
  Also read `Adventurer`, `Perfectionist`, and the existing characteristics
  `Flirt`, `Needy`, `Gloomy`, and `Introvert`. Individual rules below use these
  exact IDs. Each matching flag contributes once.
  [Native trait IDs](https://playinzoi.com/en/guide/cheats) · [HZoi trait calls](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/TraitOutcomes.lua)
- **Relationship.** Use `Relationship:FindRelationshipStatData(other:GetEntityId(), "Romance")`
  or `"Family"` and read `.Value`. Establish spouse status with
  `Bio:GetSpouseCharacter()` and compare entity IDs. Read only Family for
  spouses and only Romance for unmarried pairs. Assign closeness `+2`
  at Family `>=30` or Romance `>=60`, `+1` at Family `10–29` or Romance
  `50–59`, and `0` below or when unknown. Read `Youth_Lover` and
  `engagement` from the native relationship list. Set `unfamiliar=1` for
  uncommitted pairs with known Romance `<30`. Set `commitment=1` for a
  named Sweetheart, fiancé, or spouse with closeness of at least one.
  Apply the relationship effects to Family for spouses and Romance for
  unmarried pairs.
  [Native relationship API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2relationshipcomponent/) · [Vanilla invitation thresholds](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance.md#having-children)
- **Emotion and energy.** `Emotion:GetCurrentEmotionTendency()` reads
  `inzoi.EB1EmotionTendency.Positive`, `Negative`, or `Natural` for neutral.
  Set `positive` or `negative` to 1 for a matching tendency, 0 otherwise.
  Compare `Emotion:GetCurrentEmotionType()` against
  `inzoi.EB1EmotionType.Tired` or `Worried` as needed. For energy, check
  `Stat:HasStat("Energy")`, read
  `Stat:GetStat("Energy")`, and normalize between the bounds returned by
  `inzoi.getB2Subsystem("FB2StatSystem"):Clamp("Energy", value)` with
  `-1e9` and `1e9`. Defer an optional conversation if `Tired` or normalized
  energy is below `0.30`. A refusal or request to stop takes effect even
  when a Zoi is tired. [Emotion API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2emotioncomponent/) · [HZoi stat reads](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/EncounterConsequences.lua)
- **Ambition and privacy.** Read the Ambition component's
  `GetPlayingAmbitionItemId()` and `GetAmbitionCurrentStep(itemId, false)`.
  Installed data identifies `Family` and `Parenting`. Start with an empty
  map of confirmed parenting steps. After checking a step's meaning in
  retail with `ambition.get`, award `familyContext=1` only for a matching
  active item and step. Treat privacy as private only when a trusted
  launcher reports it or a separately tested witness query verifies it.
  For `Helper` or `Introvert`, prefer discreet timing for a sensitive
  proposal if privacy is unverified. On an unobserved autonomous scene,
  record the exchange without displaying it. An urgent request to restore
  or stop can be acted on in any venue.
  [Ambition API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2ambitioncomponent/) · [Ambition query](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/cli/ambition/ambition-get/)
- **Encounter intensity.** From a fresh ready coital snapshot, read the
  relevant participant's `Client.task(snapshot, id, "excitement").percent`.
  Set `ownHigh=1` at `>=65` where the value exists. Set `late=1` for a
  verified final-stage coital beat or the wearer's first in-loop crossing
  of `75` before any associated finish. For a plain manual session, a
  later crossing is one opportunity after the opening. If there is no
  task, use a trusted stage only. Define `heat=ownHigh+late`. A late
  stage can raise intensity for a Zoi whose own meter is capped low.
  Confirm the actual directed action before using any stage signal.
- **Standing intention and individual restraints.** Read `Trying`,
  `Avoiding`, or `Open` from the directed pair record. Leave an unset
  value unknown. Turn boolean inputs into 0 or 1 before scoring. Use
  `worry=1` for current `Worried` or `Uneasy` and `touched=1` for
  `Touched`. Fatigue can defer an optional opening discussion. At a
  trusted late beat, fatigue still matters to mood, and the high
  intensity rules can make a Zoi speak anyway. Store an actual refusal
  or withdrawal independently of a standing Avoiding preference.
- **Five motives.** Evaluate the following scores for each affected Zoi.
  Evaluate the child motive only when Trying is explicit or a relevant
  active parenting step was verified, and this is a conception-capable
  pair. Read all other motive scores without assuming either Zoi wants
  a child.
  - **Conceive now** = `4*Trying + 3*familyContext + closeness + commitment + positive - 3*Avoiding - unfamiliar`.
  - **Sensation** = `1 + 2*Adventurer + Flirt + heat`.
  - **Thrill** = `1 + 3*Cooperator + Adventurer + heat + unfamiliar - RiskAverse`.
  - **Closeness** = `1 + 2*Romantic + Needy + closeness + commitment + touched`.
  - **Swept up**, late beat only = `1 + 2*late + heat + Artist + positive`.
- **Decide who asks.** Rank eligible motives per Zoi. Use a stable
  choice for ties, seeded per participant and opportunity. Compute
  `urgeToAsk = topMotive - (RiskAverse + Perfectionist + worry + Avoiding + unfamiliar) + lateDrama + jitter`.
  Use `>=5` to initiate autonomously when native permission and
  timing allow it. Let the stronger initiator speak first. `jitter` is
  one stored draw of `-1, 0, or +1` per participant, decision phase
  and opportunity, stable on repeated events or reads. For initial
  dramatic tuning use `lateDrama=late`. This favors a late impulsive
  decision without raising the odds per exposure. A player can ask
  directly even with a low score. If the player did not choose a
  motive, an inferred motive can shape delivery without disclosing a
  definite wish they never expressed.
- **Answer independently.** For an automatic reply, use the responder's best eligible motive and
  `reply = floor(topMotive/2) + closeness + heat + positive + lateDrama + jitter - 2*Avoiding - 2*RiskAverse - unfamiliar - worry - Perfectionist`.
  `>=5` is a firm yes, `3–4` is a hesitant yes, `1–2` is hesitation or
  deferral with no agreement yet, and `<=0` is a firm no. A hesitant yes
  is affirmative and may have consequences. If the controlled Zoi lacks
  native permission for an automatic answer, present the partner's question
  on the game's pausing relationship choice card. Use the answer to select that Zoi's
  spoken reply. Leave protection unchanged if the prompt is dismissed
  or the encounter context changes.
- **Use a different appeal when there is hesitation.** Allow up to
  three approaches per directed pair and session, including the first
  ask. A follow-up needs a previously undecided reply, four seconds
  of active playback since that reply, and a new recognized beat before
  the finish. If the initial ask was early, use a confirmed middle-stage
  shift or first wearer excitement crossing of `45` for the second,
  then the first late beat for the third. A late first ask can stand alone.
  For a follow-up, choose a reason or reassurance based on the concern
  the other Zoi expressed. Apply `+1` to the next reply when they
  wanted reassurance and directed closeness is at least `1`. Apply
  `-1` when they are worried or unfamiliar and the asker simply
  presses again. These are per-approach adjustments. A firm no ends
  persuasion, and a yes ends the live request. Withdrawal or Stop is
  always available.
- **Ask to restore protection.** On an OFF row, an express request to
  restore or stop takes priority. An NPC can also initiate an ON request
  at `2*Avoiding + 2*RiskAverse + Perfectionist + unfamiliar + worry - heat >= 2`
  when no current affirmative agreement covers this situation. After
  an agreement, re-evaluate once when a shift in the actual situation or
  mood justifies withdrawal. Await confirmed ON or choose a different
  activity or stop. The active wearer can have several partners, so apply
  the affected-pair rule in 07.
- **Reconsider after the encounter.** After restoration and at the first
  available check at least ten in-game minutes later, compare the frozen
  decision to fresh mood and intensity. For a Zoi who agreed to go without
  protection and did so, use `2*hesitant + 2*AvoidingAtDecision + RiskAverse + Perfectionist + Gloomy + 2*worryNow + heatFell + lateDramaAtDecision - 2*TryingAtDecision - positiveNow`.
  Use `>=4` for a regret or worry reaction. `heatFell=1` when the Zoi
  agreed in a heated beat and has since returned to a non-heated
  situation. For a Zoi whose proposal was declined, choose a separate
  disappointment or relief reaction from their recorded motive and
  current emotion. The afterthought uses what the Zoi saw and chose.
  It can occur even if there was no finish or no pregnancy. Keep a
  discovery reaction for when the Zoi actually learns the result.

- **Settle a shared relationship consequence.** For a refusal the
  requester experiences as painful, require a spoken or recorded
  awkward reaction that the other Zoi also experienced. A proposed
  gate is child or closeness motive score at least `5` and
  `Romantic` or `Needy` for the requester. Apply `Romance -2` for
  unmarried pairs or `Family -2` for spouses, once per encounter.
  If one Zoi expresses worry or disappointment and the other offers
  real reassurance that is accepted, apply `Romance +2` for unmarried
  pairs or `Family +2` for spouses.
  A candid platonic support exchange can grant `Friendship +2`
  in its own completed interaction. The chosen exchange and who heard it
  are facts in the record. Choose the last qualifying exchange at
  successful scene cleanup so a later reassurance can supersede an
  earlier sting. A private regret, routine agreement, or pregnancy roll
  alone produces no stat write. Use a single key per pair and scene for
  the Romance result and a separate interaction key for later support.
  [Native relationship command](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addrelationship/)

### Worked decisions

These examples explore the proposed standing-intention model. Use
`jitter=0` in each example.

- **Two Zois start unprotected for different reasons.** A is Trying with
  B, has a verified active parenting step, is neutral, and has directed
  Romance 66. Conceive now is `4+3+2=9`. A asks in the staged lead-in. B
  has `Romantic` and `Needy`, directed Romance 62, is `Touched` and Open.
  Closeness is `1+2+1+2+1=7`. B's neutral-tendency reply would be
  `floor(7/2)+2=5` even without the positive-tendency point. B can say
  yes for closeness. If the owner confirms before entry, they begin
  without protection.
- **A late thrill, a hesitant yes, and regret.** A has `Cooperator` and
  `Flirt` and reads Romance 24. In the opening A's thrill score is `5` and
  unfamiliarity brings the proposal to `4`. A stays quiet. Late, A has
  `heat=2` and thrill `7`. The proposal is `7-1+1=7`. B has `Romantic`
  and `Needy`, Romance 55, Avoiding standing intention, neutral mood,
  and `heat=1` from the late beat without high personal excitement.
  B's closeness motive is `5` and the reply is `2+1+1+1-2=3`. B
  hesitantly agrees. Afterward, hesitation, standing Avoiding, the fall
  from the moment, and late drama alone give B `2+2+1+1=6`.
  Regret can fire even if they switched to a non-coital activity before
  either finished.
- **A cautious partner says no.** An Avoiding Zoi with `Risk-averse`,
  known unfamiliarity, worry, no closeness and neutral mood has a
  highest opening motive of `1`, so the reply is `0-2-2-1-1=-6`.
  There is no autonomous re-ask. A player
  can see the partners continue with protection, choose something else,
  or stop and leave with different feelings.
- **A refusal stings and a later reassurance changes the result.** A
  `Romantic` proposes with a closeness motive of `6`. B says no, A
  goes quiet, and both experience an awkward close. That can settle as
  `Romance -2`. If B instead notices and says they still want to be
  close, and A accepts the reassurance, the later qualifying exchange
  settles as `Romance +2`. A's private feelings can still be mixed.
- **The same finish, different stories.** Two otherwise eligible player-
  authorized encounters have a confirmed OFF row at the vaginal finish.
  One receiving Zoi was Trying and the other had agreed despite Avoiding.
  With a test draw of `0.06` and base probability `0.10`, both follow the
  same native handoff. Discovering a pregnancy can make one feel elated
  and the other wish the encounter had gone differently.

## Concrete Lua algorithms

These algorithms retain the original design and potential follow-ups. The
release summary and linked source describe what is running today. A
**retail check** is a test to repeat when you change the affected behavior.
An **integration** needs an owner or launcher to supply the corresponding
authority or metadata.

| Idea | Algorithm |
| --- | --- |
| **01 · Let playable encounters matter** | Register a SceneZOI SDK subscriber with `scope="all"`. Observe `session_started`, `node_entered`, `plan_stage_changed`, `task_completed`, and `session_ended`. Scope runtime state by `instance_id` and `session_id`. Read directed coital actions with `Client.actions` from the completion event. Native family-planning interactions do not feed this observer. Use the same negotiation in manual and launcher-owned sessions. [SceneZOI SDK](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md) |
| **02 · Make a decision during the lead-in** | Read verified `stage_intent` from HZoi Gameplay and use stage 2 as a lead-in when the intended pair has an available barrier policy. Preserve a confirmed decision for the exact pair through session end or a direct policy change. If the lead-in is unavailable, evaluate the first eligible coital beat or a later recognized beat. The active action still supplies the pair and finish. [Staged protection source](../workspace/lua/B2/SceneZOIPregnancy/StagedProtection.lua) · [HZoi Gameplay's stage metadata](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/autonomous-scene-start.md) |
| **03 · Give each Zoi an intention and a reason** | Store `intention[actor][partner]` as Trying, Open, Avoiding, or unset, with a verified save scope. Read the native score inputs separately for each Zoi and rank the five motives in the companion rules. At each valid decision freeze each Zoi's standing intention, score inputs, motive and reply. Use a separate per-opportunity draw for behavior. Track what each Zoi actually expressed separately from their leading private motive. Let a Zoi accept for a different reason without changing their standing intention. Freeze the receiving Zoi's intention again at the verified exposure. |
| **04 · Make manual direction matter** | Listen for the committed Barrier Protection policy and deduplicate the `player_change` receipt by its click ID where available. Its `participant_id` is the controlled Zoi at the click, independent of the wearer. Check the directed pair and the adult eligibility rule. Handle a direct vaginal OFF click in `ManualProtection`. A click scoped to a supported non-vaginal action or an explicit `lead_in` goes to `NonCoitalProtection` for a possible review when the same pair reaches its first vaginal loop. [Manual protection source](../workspace/lua/B2/SceneZOIPregnancy/ManualProtection.lua) · [Lead-in review source](../workspace/lua/B2/SceneZOIPregnancy/NonCoitalProtection.lua) |
| **05 · React when the scene changes the context** | On a ready playing loop, resolve the directed pair and read the wearer's committed policy. Each pair keeps its agreement for later matching contact. At first vaginal entry, review an earlier manual OFF choice scoped to a lead-in or non-vaginal action if AUTO restores protection and the pair has neither a known pregnancy nor an infertility flag. Hold the finish while the partner reacts, then apply the confirmed answer for the pair. The effective protection row can retain an agreement or follow the automatic default after the wearer changes partners. [Group scenarios](group-scenes.md) |
| **06 · Ask to use protection** | An extension could make a Zoi request ON after an unprotected start or a change of mind and use the same pair, prompt, and policy receipt checks as 07. The release handles restoration through a direct switch and protects a pair during review after an earlier non-vaginal OFF click. [Release summary](#what-the-release-implements) |
| **07 · Ask to remove protection** | With committed ON, evaluate motives and speaking threshold for each Zoi. Compete eligible requests by score, then use a stable tie break. Collect each Zoi's own answer under their native autonomy options, or use the response from the active player's prompt. Record each recognized beat and wait for the next genuine opportunity before repeating. Apply the persuasion limits below. When both have valid affirmative answers, send `decisionId`, host/session/revision, directed pair, wearer, expected and desired ON values, and authorization to the owner. The owner rejects stale, duplicate, or superseded requests and reports the result only when committed. A wearer's policy is shared. If more than one directed pair would be affected, require agreement for all impacted pairs before automatic OFF. An unreadable or conflicting pair leaves the policy unchanged. [Policy ownership](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#participant-action-policies) |
| **08 · Let the answer change the scene** | A firm or hesitant yes can proceed once the wearer policy matches. A request to restore or stop cancels pending OFF. Offer a suitable alternative only when `get_navigation` and reviewed action metadata identify it. An observing add-on leaves routing to the player or a cooperating creator. Use an approved `interrupt` lease and `request_stop` for an explicit stop or confirmed autonomous decision to end. Play separate close lines for respectful acceptance, frustration, and withdrawal. An observer cannot veto a transition in progress. Guaranteed enforcement before the first unprotected contact needs a pre-entry or owner gate. [SceneZOI controls](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md) |
| **09 · Respect autonomy and player direction** | Use the native Autonomy and Allow Pregnancy options for automatic asks and answers, including for the currently controlled Zoi. If an eligible partner asks a controlled Zoi who lacks permission to answer automatically, the native Common ChoiceCard shows the two Zois, the localized question, and the contextual replies. A valid acceptance authorizes OFF for that pair after the spoken reply, including an agreement made during the staged lead-in. A refusal or the card's negative timeout default preserves the protection policy and plays the personality-shaped refusal and follow-up. Dismissal or changed context cancels the pending choice. Check effective `AutonomyEnable` for each autonomous decision from before SceneZOI pauses ordinary autonomy. Read `AllowPregnancy` through `inzoi.getB2Manager("FB2AutonomyOptionManager"):ResolveToggleOption(zoi, option)` and the native `EB1AutonomyOptionType`. Require both Zois' permission before applying an autonomous agreement or a native autonomous pregnancy handoff. For an unprotected AUTO rule, check [who started the encounter](development.md#read-the-finish). Store `requestOrigin`, each `answerOrigin`, and `sessionOrigin` separately. Use trusted initial producer annotation for `sessionOrigin`. Stage/plan Auto and current possession are independent. A qualifying completion under a committed player-approved OFF decision uses the player-authorized pregnancy path even if an NPC launched the session. Preserve the NPC as the recorded launch origin. Unknown start provenance stays observation-only for conception. Revalidate on commit when settings or possession change. A direct Barrier Protection click cancels a pending prompt and records an independent decision. [Native resolver](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2autonomyoptionmanager/) |
| **10 · Use the opening and final stages** | Use first ready coital entry, an attested intermediate turn, and one possible late beat per directed pair. A staged lead-in can take the opening slot. HZoi Gameplay's four stages favor opening activities in stages 1–2 and coitus in 3–4, with fallback routes. `plan_stage_changed` can describe the outgoing node. Mark the beat and verify the next `node_entered` or same-loop `get_session` before using stage 4 as late. Manual sessions detect the wearer's first in-loop `Client.task(...).percent` crossings of 45 and 75 via bounded `get_session` polling. No dialogue replays on the same beat. Speak the request and any reply in order. The game's relationship choice card captures a player answer to the partner's question. The existing Barrier Protection switch starts an independent decision. Use a caller-owned `completion_hold` and zero task rate during visible dialogue. Clear only this add-on's hold on timeout, commit, navigation, Exit, or lost authority. [HZoi stage builder](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/EncounterArguments.lua) · [SceneZOI task controls](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md) |
| **11 · Make the actual finish matter** | Accept `event.name=="task_completed"` with a completed `excitement` task and `completion_event=="orgasm"` in a playing loop. From `Client.actions(event, event.participant_id)` keep the active `vaginal_sex` action where `action.actor==event.participant_id`. Use the unique target as the receiving Zoi and deduplicate repeated entries for that pair. `performer` assigns animation movement. Skip non-coital completions, ambiguous targets, and concurrent anal and vaginal actions for the same actor. Check native eligibility for the directed pair, including the actor's and target's sex, before making a draw. [SceneZOI events](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#events-and-ownership) |
| **12 · Follow committed protection** | Read `event.participant_policies["barrier_protection.external"].participants[tostring(actorId)]` from the completion event. An unavailable row is unknown. Check the pair's vaginal infertility flag first. An `infertile_pair` outcome skips the draw regardless of the switch. Otherwise ON is protected. For OFF, verify any scoped decision and its authorization for that exact pair. An AUTO outcome requires a matching rule to report `auto_rule_unprotected`. A skeleton mismatch affects the mesh while the committed event still supplies protection state. [Finish classifications](development.md#read-the-finish) · [Finish observer](../workspace/lua/B2/SceneZOIPregnancy/Observer.lua) · [Barrier Protection integration](https://github.com/acepleiades/SceneZOI-Barrier-Protection#integration) |
| **13 · Allow planned and unplanned conception** | Check the native pair condition at exposure after verifying both Zois are adults. The condition checks physical reproductive compatibility, the receiver's pregnancy status, household capacity, and interaction context. Use the native condition route in 14. For one eligible target insert an exposure record once per `(saveBranch, instance_id, session_id, participant_id, task.id, completion_index, targetId)`. Store the origin completion key for routed finishes. Record game ticks, the intended genetic partner, frozen intention and agreement, the protection snapshot, one uniform draw `u` in `[0,1)`, and the configured base probability `p0`. With the default `p0=0.10`, qualify when `u<p0`. Use the saved draw on callbacks and reload. Explicit Avoiding at exposure can lead to an unwanted or conflicted discovery. Save both private motives and what each Zoi actually expressed. A mutual trying agreement or one Zoi's Trying intention influences presentation only. Missing events produce no inferred rolls. Use `1-(1-p0)^n` to check how the chance accumulates over n distinct eligible finishes without emergency contraception. |
| **14 · Let inZOI take over** | **Retail check.** Check the actual pair and trusted start provenance. Require successful `session_ended` and participant restoration. Reacquire both Zois and check age, `CanPregnancy`, `Bio:IsPregnant(false)`, and `CanPregnancyCheckFamilyCount()`. Keep an existing pregnancy. In the live session, claim at most the earliest passing attempt per receiver and wait for the save-scoped journal to acknowledge that claim in the current loaded generation and save epoch. B2 save notification cancels pending work even if SceneZOI reports ordinary Exit. Reject stale acknowledgements, a provisional journal, unavailable participants, and timeout. Recheck eligibility before the writer. The tested route prepares the expected genetic parent and triggers the stock pregnancy-test buff. Verify `GetCurrentPregnancyState()` and `GetCurrentPartnerGeneticEntityId()` before recording success. Restored pending and claimed records are inert. If a native call returns ambiguously, read back the pregnancy state and parent. The first playable loop leaves that attempt settled without a retry. [Pair condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/) · [Bio](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2biocomponent/) · [Pregnancy commands](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-pregnancy/) |
| **15 · Make discovery its own moment** | Leave tests and progression to inZOI. Match the start and finish of the stock success action on `Toilet01` or `Toilet04`. The same pregnant Zoi must move from the hidden `PregnancyTest` state to a pregnancy visible under `Bio:IsPregnant(true)`, with the same genetic partner. Emit `pregnancy_discovered` only after that readback. Aborted and failed tests produce no discovery event. Keep the native result and feedback. [Development checks](development.md#native-discovery-and-partner-disclosure) |
| **16 · Let a Zoi regret a real choice** | After cleanup, evaluate 03 and the delayed reconsideration rule for each Zoi at the first check after ten in-game minutes. Record what they actually decided or experienced, including a refusal, a switch that stuck, a withdrawal, or a non-coital ending. Pick one localized `FB1BuffDetail` and `Buff:AddBuff(buffId, detail, "None")` per phase and Zoi. Use, for example, *Caught Up in It*, *I Wish We Had Waited*, *That Stung*, or *I Meant What I Said*. Discovery can trigger a separate authored moodlet after native knowledge changes. Compute relationship effects independently in 25. [Existing HZoi moodlet calls](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/WitnessNative.lua) |
| **17 · Leave space for the aftermath** | After discovery the player can use the native **Share News of Your Pregnancy** interaction or keep the news private. Use the game's spouse branches or the friend branch for an eligible unmarried partner. Record partner disclosure only when the pregnant Zoi tells the current genetic partner and the native heard-news effect identifies that speaker. The game also allows telling other close Zois. Those conversations never count as telling the genetic partner. A future private discussion for a partner outside native eligibility, or a more personal follow-up for a tired or introverted Zoi, can build on these facts. [Native interaction data](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance-interactions.csv) |
| **18 · Let the Zois speak during the scene** | Build an ordered list of native lines from the expressed motive, each Zoi's traits and mood, and the response. Submit the visible exchange to SceneZOI at priority 100. Hold the active excitement tasks while it plays. A refusal can close with a third line and a localized walkout reason. A controlled Zoi awaiting player input has no scripted reply. Scene changes, loss of focus, and Exit release an interrupted exchange. [Pregnancy speech bridge](../workspace/lua/B2/SceneZOIPregnancy/SessionSpeech.lua) · [Shared queue guide](https://github.com/acepleiades/SceneZOI/blob/main/docs/session-speech.md) |
| **20 · Remember choices that changed something** | Use `FB2RelationshipComponent:TryAddRelationshipRecordData(otherId, recordId)` after a resolved exchange. State what happened to the condom and reflect the reason the speaker actually expressed. Select the requester and responder versions separately when they know different things. A player's direct switch uses neutral motive wording unless they answered an explicit request. Add the pair’s shared decision to both directions and a private reconsideration to the affected owner only. Let inZOI style the log and its new-entry indicator. Keep pregnancy and birth milestones native. |
| **21 · Fit the scale of a life-sim day** | Use `inzoi.FB2TimeManager.StaticGetCurrentTicks()` and `600000000` ticks per in-game minute, as in HZoi Gameplay. An example follow-up becomes available at `recordedAt + 120*600000000`, roughly four real minutes at the nominal day rate. Compare against an absolute due tick on game updates and on the next relevant household load. If the clock jumped past a private follow-up, preserve one opportunity. Reset in-memory queues on changing save or rolling the clock back and reload that branch's records. Use active playback time for a scene prompt and the simulation clock for story or kit deadlines. Use native timing for pregnancy and test availability. [Time API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2timemanager/) · [HZoi scheduling example](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/NpcInitiative.lua) |
| **22 · Give the First Aid Kit a new use** | Append an adult player-controlled action to the `Normal` selection sets for `MedicalKit01` and `MedicalKit02`. A hidden eligibility marker makes the option available when an emergency contraception window is open and the Zoi can still take a dose for that encounter. The draw stays hidden. Match the real native action start and finish to its actor, kit, and queue, then recheck the exposure and native pregnancy state. The action reuses a stock animation and appears alongside the kits’ usual actions. [Selection-set schema](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b1/structs/fb1objectselectionsettablerow/) |
| **23 · Resolve prevention before pregnancy** | After clean scene restoration, keep each eligible exposure open until `exposedAt + 720*600000000` simulation ticks. A completed dose covers every eligible exposure still within its window for that Zoi. At expiry, an exposure covered by a dose always closes as prevented. Without a dose, compare the original draw with the current 10% threshold, including when resuming an open window from an older save. A later exposure gets its own window. If a native pregnancy is already underway, close the exposure and preserve that pregnancy. On completing a dose, choose at most one private moodlet based on the Zoi's active Parenting ambition, existing traits and current mood. Its text can express regret, relief or mixed feelings. A Zoi without a strong cue can simply move on. |
| **24 · Share techniques with HZoi Gameplay** | HZoi Gameplay already reports launch origin and stage intent. Its walk-in exchanges use the shared speech queue at priority 50. Pregnancy uses priority 100 for protection conversations. Both add-ons keep their own scene decisions and use SceneZOI to coordinate visible delivery. [HZoi Gameplay witness conversations](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/gameplay-authoring.md#witness-conversations) |
| **25 · Let a conversation change the relationship** | After clean cleanup, choose at most one relationship change for a significant exchange per pair. For a shared refusal, the requester's leading motive must be closeness, with a closeness score of at least five and the Romantic or Needy characteristic. An accepted reassurance can supersede the refusal effect. Apply a delta of two to Romance or, for spouses, to Family. A future platonic follow-up could use Friendship. [Current effects and thresholds](../workspace/lua/B2/SceneZOIPregnancy/Consequences.lua) |
| **26 · Let offscreen choices surface naturally** | For a verified NPC-started session that is offscreen, use the same confirmed choices and eligibility checks. Suppress player-facing prompts and announcements. No hidden result should cause a pregnancy moodlet or a knowledge flag. Keep native tests, discovery stages, and icons authoritative when the player later controls that Zoi, with optional follow-up only once the relevant Zoi actually knows. Verify the five-roommate pattern with both effective `AllowPregnancy` settings and native played-household eligibility. Record whether inZOI or this add-on started each pregnancy. |

### Native pair and handoff prototype

This section records the initial API survey. The release calls
`CanPregnancy`, prepares the genetic parent, and applies the native
pregnancy-test buff before confirming the hidden stage and parent.
[Released handoff](../workspace/lua/B2/SceneZOIPregnancy/NativePregnancy.lua)

For the initial gate, compare the actor's and target's `Bio:GetGenderType()`
to `inzoi.EB1GenderType.Male` and `Female`, respectively. Retail-test that
this mapping agrees with the native pregnancy condition on Zois whose
gender identity or appearance differs from the physical value. A
complementary pair check alone does not establish which participant can
receive the pregnancy. Keep the direction from the verified action. Review
any future native expansion of this rule against the game first.
[Bio fields and methods](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2biocomponent/) · [Native pregnancy condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/)

Pass the verified receiver as Self and the source as Target to
`inzoi.FB2ScriptContext(receiverId, sourceId, inzoi.EB1ScriptReason.Coop)`.
Set the proposed context's `PlayReason` from the verified start. Create an
`inzoi.FB1Condition()` with `BaseObject=inzoi.EB1BaseObject.Self`,
`Command=inzoi.EB1ConditionType.CanPregnancy`,
`CompareType=inzoi.EB1CompareType.Equal`, and the usual defaults for the
remaining fields. Call the documented
`B2Script_Marriage.Condition_CanPregnancy(context, condition)` with the
retail binding `inzoi.B2Script_Marriage` to be confirmed in the disposable
save. A native condition row with the same values is the comparison case.
If the B2 Bio start does not preserve the expected discovery flow, compare
two `B2Script_Marriage.Execute_Pregnancy(context, command)` calls with an
`FB1Execute` for each, `BaseObject=Self`, `Command=Pregnancy`, and
`S1="Prepare"` followed by `S1="Start"`. Verify start state and parent
readback before enabling one of the two routes.
[Marriage script bindings](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/scripts/b2script-marriage/) · [Script context fields](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/scripts/fb2scriptcontext/) · [Native pregnancy commands](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-pregnancy/)


### First implementation and verification

This is the original implementation order. For the released behavior,
start with the [regression checks](../README.md#develop-and-verify).

1. Start with 01 and 11–12 in log-only mode. Test standing, bed and
   sofa finishes with protection ON and OFF. Check mesh mismatch, missing
   wearer, non-coital completion, conflicting targets, and a multi-Zoi
   case in which the performer differs from the actor.
2. Prove 13–15 with forced draws on disposable saves, including native
   refusal, full household, existing hidden pregnancy, blocked autonomy,
   a completion after switching to a non-coital loop, interrupted start,
   and save forks. Exercise in-world discovery and parentage. If retail has no
   suitable save-bound API, evaluate a namespaced hidden native Buff as a
   storage prototype. Release durable journal behavior only after testing
   the fields, branch isolation, and recovery.
3. Implement 02–10, 16, 18, 25, and 26 with the confirmed barrier bridge
   and trusted launcher provenance. Test the three-approach cap and a
   firm no at each beat, hesitation turning into agreement, a late
   withdrawal, manual supersession of a pending automatic decision, a sting reversed by
   reassurance, and different outcomes for an observed and offscreen
   session. Force a refusal before a near-ready completion.
4. Expand 17 and 20 and test that discovery stays private through
   household switches and that shared memory views respect disclosure. Then
   test 22–23 with ordinary kit interactions, fast-forward, multiple
   eligible exposures, and the exact deadline. Abortion remains outside
   the design.

Observe a planned start with different motives, an offscreen surprise,
and a protected encounter with lasting fallout. Ask what somebody chose
and what they did next. Rebalance if rerolls, repetitive prompts, or missed
deadlines are the part they remember.
