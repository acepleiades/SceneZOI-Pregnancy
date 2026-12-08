# SceneZOI Pregnancy gameplay and algorithms

This is the implementation companion to the [design proposal](../README.md).
The first table describes what players and Zois experience. The second uses
the same numbered ideas to specify what the mod reads, decides, and changes.

SceneZOI Pregnancy handles conception during adult encounters. inZOI owns the
pregnancy itself, including testing, progression, birth, genetics, and the
family tree. First-playable dependencies are SceneZOI, Barrier Protection, and
a pack with a reviewed finish. HZoi supplies the initial finish and the
Barrier Protection attachment assets. HZoi Gameplay adds an optional way
to start encounters. At the default 48-minute day, a day is roughly a year
for story pacing. Use in-game hours for follow-ups and leave the native
pregnancy clock to inZOI. [SceneZOI gameplay ideas](https://github.com/acepleiades/SceneZOI/blob/main/docs/gameplay-mod-ideas.md#how-would-you-create-a-pregnancy-mod-for-scenezoi) · [Default day length](https://playinzoi.com/en/news/9309)

## Gameplay ideas

| Idea | How it plays |
| --- | --- |
| **01 · Let playable encounters matter** | Play or observe a manual SceneZOI encounter, an HZoi Gameplay encounter, or a compatible add-on's encounter. The pregnancy mod adds decisions and consequences inside those encounters. Native family-planning interactions stay available. |
| **02 · Make a decision during the lead-in** | A staged encounter can start with one Zoi already wanting to go without protection. One partner might be thinking about a child and the other about closeness. Show the decision late in the lead-in or reveal it in a brief opening exchange. When both agree and the switch is confirmed, they can start the coital scene unprotected. |
| **03 · Give each Zoi an intention and a reason** | Avoiding, Open to it, or Trying describes what a Zoi usually wants with that partner. In the moment they may want a child, prefer the sensation, enjoy the risk, seek closeness, or get carried away. Their partner can say yes for a completely different reason. An Avoiding Zoi can waver and later regret it. |
| **04 · Make manual direction matter** | Either involved Zoi can use an in-scene request to bring up removal. The existing Barrier Protection switch also lets the player direct the wearer. A deliberate switch and a short conversation tell different stories. The partner's reaction can make either memorable. |
| **05 · React when the scene changes the context** | Entering a scene without protection can be the result of an earlier agreement, an automatic policy change, or player direction. An opening exchange can reveal a prior agreement. A worried Zoi might raise the subject even if neither touched the switch. |
| **06 · Ask to use protection** | Either Zoi can ask when an unprotected scene starts or after having second thoughts. The decision can defuse the situation, spoil the moment, or end it. A Zoi who changes their mind gets another chance to speak. |
| **07 · Ask to remove protection** | Either partner can make the request. One exchange can be about conceiving, another about sensation or a rush of risk. A Zoi who said let me think early may give a hesitant yes later when the scene gets more intense. A deliberate yes can still feel like a mistake afterward. |
| **08 · Let the answer change the scene** | A yes can be firm or hesitant. A no or a withdrawal can lead to protection, a change of activity, or stopping. The partners can leave warmly, annoyed, embarrassed, or relieved. |
| **09 · Respect autonomy and player direction** | With the setting on, the player can watch two NPCs make a risky decision for themselves. When a controlled Zoi is involved, give the player a role in the exchange. Observe the game's effective childbirth autonomy setting when Zois make their own choices. |
| **10 · Use the opening and final stages** | An opening line can establish what both want at the start. A late question can feel like a departure from the plan. A staged session gives recognisable opportunities for these beats. A manual session can use first coital entry and rising excitement. Most scenes need little or no dialogue. |
| **11 · Make the actual finish matter** | A pregnancy attempt follows a supported internal vaginal finish. Withdrawing, changing to a non-coital activity before finishing, or stopping can still produce a story about a decision. In a multi-Zoi scene, the directed action identifies the Zois who could become genetic parents. |
| **12 · Follow committed protection** | Protection that the game has committed for the actor at the finish prevents a roll. This still works when an incompatible skeleton leaves the original attachment visible. A quick toggle while the appearance updates resolves according to the committed state at that instant. |
| **13 · Allow planned and unplanned conception** | A mutual decision to conceive can come from a moment inside a scene. An equally deliberate decision made for sensation or closeness can lead to surprise. The same pregnancy can be wanted by one Zoi and unwanted by the other. |
| **14 · Let inZOI take over** | Once the scene restores the Zois and settles its outcome, native gameplay handles the pregnancy. A pregnancy the game already started keeps its own history and parentage. A scene involving several possible partners can start at most one pregnancy for a given Zoi. |
| **15 · Make discovery its own moment** | The receiving Zoi learns through the native pregnancy-test flow. The encounter can end with uncertainty and the household can carry on while the player follows the story. The other partner learns through a separate disclosure. |
| **16 · Let a Zoi regret a real choice** | A Zoi can feel pleased or thrilled in the moment and anxious or angry with themself afterward. Their partner may feel relief or interpret the choice as a new level of commitment. Regret and disappointment can come after a protected encounter or after an encounter that never produced a pregnancy roll. |
| **17 · Leave space for the aftermath** | A later private conversation can reveal why the Zois thought they had agreed, what each expected, or that one of them is worried. A Zoi who learns about a pregnancy can decide who hears the news or choose a trusted confidant first. Uncommitted partners can still matter to each other's stories. |
| **18 · Let the Zois speak during the scene** | Short speech bubbles at the opening or near the final stage can show who made the request and how the other Zoi replied. A later thought belongs to the Zoi experiencing it and can contradict what they said earlier. |
| **19 · Text later and arrange a conversation** | A check-in can be apologetic, affectionate, or ask to talk about an assumption. A Zoi can choose to tell their partner after personally discovering a pregnancy. Preserve the option if the player fast-forwards or switches households. |
| **20 · Remember choices that changed something** | A late change of mind, a particularly difficult discussion, or a disclosure can matter enough to remember. Use native pregnancy and birth milestones for the rest of the story. |
| **21 · Fit the scale of a life-sim day** | Decisions stay brief enough for the encounter. Later opportunities use in-game hours so an ordinary day can take the household from a decision to a follow-up. Players can pause, sleep, speed through a day, or watch another household without losing a private conversation. |
| **22 · Give the First Aid Kit a new use** | A later feature offers **Take Emergency Contraception** to a Zoi with a recent qualifying exposure. Use the familiar wall or countertop kit. The option and its time window help the player decide while there is still a choice. |
| **23 · Resolve prevention before pregnancy** | The kit acts on eligible exposures that have already happened. A later encounter carries its own risk. The decision remains meaningful even when the earlier encounter would have led to no pregnancy. Native pregnancy takes over once it has begun. |
| **24 · Share techniques with HZoi Gameplay** | HZoi Gameplay launches and stages encounters. It can independently reuse the same pattern for short speech, contrasting reactions, texts, or memories. Reading native traits and ambitions gives both mods the same character foundation. |
| **25 · Let a conversation change the relationship** | A Zoi can take a respectful refusal personally if the request meant something to them. Another couple might feel closer because one of them admitted being afraid and received a real reassurance. The shared exchange can shift Romance or Friendship in the first playable version. |
| **26 · Let offscreen choices surface naturally** | Autonomous Zois can make these decisions out of view. The player may later take control of one of them and see inZOI's pregnancy indicator, as in the five-roommate save. The game can keep the story private until the Zoi who knows chooses to tell someone. |

## Implementation conventions

**Engine inputs, mod state, and tuning.** Identifiers from the game and
SceneZOI are written as code. Fields such as `intention`, `decisionId`, and
`exposedAt` are proposed internal data. Values in the scoring tables, rates,
and deadline examples are starting points for playtesting. They are gameplay
settings, separate from the game's native interaction weights.

**Event identity.** Resolve SceneZOI participant IDs by setting an
`inzoi.FB1EntityId().Value` from the numeric ID and passing that entity ID to
`inzoi.getB2Manager("FB2EntityManager"):FindCharacter(id)`. Reacquire native
objects immediately before a side effect. Keep the host instance from the
SDK callback together with the session ID. Use a tested save-branch
identity to scope persistent records, pair intentions, and idempotency
keys. The development observer may keep these in memory. Persistent mutation
requires proof across save, reload, Save As, and rollback. Mod settings
stored outside the save are suitable for preferences such as odds and
opt-in switches. [HZoi native lookup example](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/EncounterConsequences.lua) · [SceneZOI SDK events](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#events)

**Adult eligibility.** Read both `Bio:GetGrowthStep()` values. Accept
`inzoi.EB1GrowthStep.Youth` (Young Adult), `Adult`, `Old`, or `Elderly` in
the mod's adult filter, then check the native pair condition. Treat
unrecognized stages as ineligible. Pack role labels such as `male` and
`female` only identify animation bindings.
[Bio API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2biocomponent/) · [Native growth stages](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b1/enums/eb1growthstep/)

**Direction.** `intention[A][B]` is A's intention with B. `Romance(A,B)` is
the value read from A's Relationship component targeting B. A perception,
reply, or message is attached to the Zoi experiencing it and a specific
decision or disclosure. Current possession only describes who the player
controls now. It does not establish how a session began.

**Evidence.** The SceneZOI observer, Barrier Protection state, and native
moodlet patterns can be built with existing surfaces. Some rows need a
retail test, a launcher annotation, or cooperation from the Barrier
Protection owner. Those requirements are stated where they affect the
algorithm. The initial in-game proof recorded different roll decisions for
ON and OFF. It ran in log-only mode.

## Native personality inputs and decision rules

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
  `Bio:GetSpouseCharacter()` and compare entity IDs before using Family.
  Assign closeness `+2` for own Romance `>=60` or spouse Family `>=30`,
  `+1` at Romance `50–59` or spouse Family `10–29`, and `0` below or when
  unknown. Set `unfamiliar=1` only for known non-spouses with own Romance
  `<30`. For optional support use directed `Friendship` as well. A high
  score is a reason to bring something up and gives no permission to act.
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
  For `Helper` or `Introvert`, prefer the discreet panel for a sensitive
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
  - **Conceive now** = `4*Trying + 2*familyContext + closeness + positive - 3*Avoiding - unfamiliar`.
  - **Sensation** = `1 + 2*Adventurer + Flirt + heat`.
  - **Thrill** = `1 + 3*Cooperator + Adventurer + heat + unfamiliar - RiskAverse`.
  - **Closeness** = `1 + 2*Romantic + Needy + closeness + touched`.
  - **Swept up**, late beat only = `1 + 2*late + heat + Artist + positive`.
- **Decide who asks.** Rank eligible motives per Zoi. Use a stable
  choice for ties, seeded per participant and opportunity. Compute
  `urgeToAsk = topMotive - (RiskAverse + Perfectionist + worry + Avoiding + unfamiliar) + lateDrama + jitter`.
  Use `>=5` to initiate autonomously when the setting, authority and
  timing allow it. Let the stronger initiator speak first. `jitter` is
  one stored draw of `-1, 0, or +1` per participant, decision phase
  and opportunity, stable on repeated events or reads. For initial
  dramatic tuning use `lateDrama=late`. This favors a late impulsive
  decision without raising the odds per exposure. A player can ask
  directly even with a low score. If the player did not choose a
  motive, an inferred motive can shape delivery without disclosing a
  definite wish they never expressed.
- **Answer independently.** For an NPC use their own best eligible motive and
  `reply = floor(topMotive/2) + closeness + heat + positive + lateDrama + jitter - 2*Avoiding - 2*RiskAverse - unfamiliar - worry - Perfectionist`.
  `>=5` is a firm yes, `3–4` is a hesitant yes, `1–2` is hesitation or
  deferral with no agreement yet, and `<=0` is a firm no. A hesitant yes
  is affirmative and may have consequences. Use the player answer in
  NPC Only mode for a controlled Zoi. In Full mode, an automated answer
  can stand if there is no competing player action. Leave protection
  unchanged if the current choice is undecided or expires.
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
  `Romantic` or `Needy` for the requester. Apply `Romance -2` once.
  If one Zoi expresses worry or disappointment and the other offers
  real reassurance that is accepted, use `Romance +2` instead.
  A candid platonic support exchange can grant `Friendship +2`
  in its own completed interaction. The chosen exchange and who heard it
  are facts in the record. Choose the last qualifying exchange at
  successful scene cleanup so a later reassurance can supersede an
  earlier sting. A private regret, routine agreement, or pregnancy roll
  alone produces no stat write. Use a single key per pair and scene for
  the Romance result and a separate interaction key for later support.
  [Native relationship command](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addrelationship/)

### Worked decisions

For these examples use `jitter=0`.

- **Two Zois start unprotected for different reasons.** A is Trying with
  B, has a verified active parenting step, is neutral, and has directed
  Romance 66. Conceive now is `4+2+2=8`. A asks in the staged lead-in. B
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
  authorized encounters have a confirmed OFF row at the reviewed finish.
  One receiving Zoi was Trying and the other had agreed despite Avoiding.
  With a test draw of `0.06` and base probability `0.10`, both follow the
  same native handoff. Discovering a pregnancy can make one feel elated
  and the other wish the encounter had gone differently.

## Concrete Lua algorithms

An **existing** surface can be used as written against the cited API.
A **retail check** is a proof to run before enabling the corresponding
effect. An **integration** needs an owner or launcher change. In particular,
the ability to see a policy and the authority to change it belong to
different clients.

| Idea | Algorithm |
| --- | --- |
| **01 · Let playable encounters matter** | Register a SceneZOI SDK subscriber with `scope="all"`. Observe `session_started`, `node_entered`, `plan_stage_changed`, `task_completed`, and `session_ended`. Scope runtime state by `instance_id` and `session_id`. Read directed coital actions with `Client.actions` and qualify finishes through `Client.data(event, namespace)` or a version-pinned reviewed map. Native family-planning interactions do not feed this observer. Use the same negotiation in manual and launcher-owned sessions. [SceneZOI SDK](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md) |
| **02 · Make a decision during the lead-in** | **Integration.** Accept an optional preview of the affected pair and lead-in opportunity from a cooperating launcher, then score both Zois as in 07. Persist an accepted decision with a scope ending on pair or route change. Before first coitus, apply the choice on a ready lead-in with a visible wearer policy row and have the launcher wait for confirmation. If the coital node is the first node, the Barrier owner or host needs a pre-start override. SceneZOI's `addon_context` only carries metadata, and `node_preparing` is an observation. On coital entry read the committed state and either play one short exchange when viewed or keep the story offscreen as in 26. If a prerequisite is missing, let the normal scene start and use the first ready coital beat. [Plan snapshots and stages](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#acceptance-progress-and-results) · [Native policy contract](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#participant-action-policies) |
| **03 · Give each Zoi an intention and a reason** | Store `intention[actor][partner]` as Trying, Open, Avoiding, or unset, with a verified save scope. Read the native score inputs separately for each Zoi and rank the five motives in the companion rules. At each valid decision freeze each Zoi's standing intention, score inputs, motive and reply. Use a separate per-opportunity draw for behavior. Track what each Zoi actually expressed separately from their leading private motive. Let a Zoi accept for a different reason without changing their standing intention. Freeze the receiving Zoi's intention again at the verified exposure. |
| **04 · Make manual direction matter** | Publish **Ask to remove protection** and **Ask to use protection** as owned panel actions in a focused session for a selected affected Zoi. Use ordinary `panel_action_clicked` and revalidate its session, revision and pair. Keep the Barrier Protection switch for direct manual direction. **Integration.** Receive the directly changed wearer's state from Barrier Protection and reconstruct initiative only from an owner-supplied origin and the captured possession at request time. Without attribution use neutral wording. Both paths wait for a committed row. From `Client.actions`, only `actor` and `target` own the directed decision. A distinct animation `performer` has no authority over the pair. |
| **05 · React when the scene changes the context** | On first ready `node_entered`, identify directed `vaginal_sex` pairs and read the actor's policy. With an accepted pair-scoped entry decision, check the expected committed row and consume the opening beat once. An OFF change driven by Auto carries no agreement by itself. When OFF and no accepted decision covers this pair, use the ask-to-restore rule per Zoi. Treat the absence of a row as unavailable. Debounce re-entry and expire the scope when the pair or route changes. In offscreen sessions record only what occurred, then let native knowledge surface on its own. |
| **06 · Ask to use protection** | With committed OFF, evaluate the restore rule in both directions. An explicit withdrawal outranks a soft request. After an agreement a fresh worry or a changed stage can make a Zoi reopen their own choice once. Offer the controlled Zoi a response in NPC-only mode. In Full mode let the Zois respond using the same rules, with manual control taking precedence. For protected continuation ask the owner to apply ON and wait for confirmation. If a Zoi insists on stopping or ON cannot be applied, use 08. A restore or stop request does not spend an ask-to-remove attempt. |
| **07 · Ask to remove protection** | With committed ON, evaluate motives and speaking threshold for each Zoi. Compete eligible requests by score, then use a stable tie break. Collect the proposer's and recipient's own answers under the applicable autonomy mode. Record each recognized beat and wait for the next genuine opportunity before repeating. Apply the persuasion limits below. When both have valid affirmative answers, send `decisionId`, host/session/revision, directed pair, wearer, expected and desired ON values, and authorization to the owner. The owner rejects stale, duplicate, or superseded requests and reports the result only when committed. A wearer's policy is shared. If more than one directed pair would be affected, require agreement for all impacted pairs before automatic OFF. An unreadable or conflicting pair leaves the policy unchanged. [Policy ownership](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#participant-action-policies) |
| **08 · Let the answer change the scene** | A firm or hesitant yes can proceed once the wearer policy matches. A request to restore or stop cancels pending OFF. Offer a suitable alternative only when `get_navigation` and reviewed action metadata identify it. An observing add-on leaves routing to the player or a cooperating creator. Use an approved `interrupt` lease and `request_stop` for an explicit stop or confirmed autonomous decision to end. Play separate close lines for respectful acceptance, frustration, and withdrawal. An observer cannot veto a transition in progress. Guaranteed enforcement before the first unprotected contact needs a pre-entry or owner gate. [SceneZOI controls](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md) |
| **09 · Respect autonomy and player direction** | Use one setting with `Off`, `NPC Only`, and opt-in `Full` modes. Off requires player initiation and lets a directly asked NPC react. NPC Only allows eligible unpossessed Zois to ask and answer while the player answers for a controlled Zoi. Full may also choose for the currently controlled Zoi. Verify effective `AutonomyEnable` for each Zoi whose decision is automated using `inzoi.getB2Manager("FB2AutonomyOptionManager"):ResolveToggleOption(zoi, option)` and the native `EB1AutonomyOptionType`. Require both `AllowPregnancy` values before an autonomously initiated OFF decision in conception-capable activity or a native autonomous pregnancy handoff. Store `requestOrigin`, each `answerOrigin`, and `sessionOrigin` separately. Use trusted initial producer annotation for `sessionOrigin`. Stage/plan Auto and current possession are independent. Preserve truthful native `PlayReason` even when adding a player reply to an NPC-started scene. Unknown start provenance stays observation-only for conception. Revalidate on commit when settings or possession change. An explicit player choice cancels a pending autonomous decision. [Native resolver](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2autonomyoptionmanager/) |
| **10 · Use the opening and final stages** | Use first ready coital entry, an attested intermediate turn, and one possible late beat per directed pair. A staged lead-in can take the opening slot. HZoi Gameplay's four stages favor opening activities in stages 1–2 and coitus in 3–4, with fallback routes. `plan_stage_changed` can describe the outgoing node. Mark the beat and verify the next `node_entered` or same-loop `get_session` before using stage 4 as late. Manual sessions detect the wearer's first in-loop `Client.task(...).percent` crossings of 45 and 75 via bounded `get_session` polling. No dialogue replays on the same beat. Offer a player choice via `set_panel_action` and a short bubble. Prototype a brief per-wearer `completion_hold` only while a real choice is pending. If confirmation cannot arrive before the finish, skip late action. Clear only this add-on's hold on timeout, commit, navigation, Exit, or lost authority. [HZoi stage builder](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/EncounterArguments.lua) · [SceneZOI task controls](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md) |
| **11 · Make the actual finish matter** | For the reviewed HZoi build, accept `event.name=="task_completed"`, `event.task.id=="excitement"`, and an approved in-place internal finish at `event.node_id=="hzoi.standing_rear"`. From `Client.actions(event, event.participant_id)` keep `action.type=="vaginal_sex"` where `action.actor==event.participant_id`; require a distinct target and deduplicate by target ID. `performer` assigns animation movement. Withdrawal, non-coital completions, incomplete routes, and unspecified finishes produce no exposure. A later authored route correlates `task_route_selected.task_route` source revision, `participant_id`, `task_id`, `completion_index`, and target node to a matching `node_entered` or `transition_completed` at the verified finish. It gets protection from that later event. A frame-specific finish waits for a reliable signal. [SceneZOI events](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#events) |
| **12 · Follow committed protection** | At the verified finish read `event.participant_policies["barrier_protection.external"].participants[tostring(actorId)]`. Emit `protected` for `on==true`, `unprotected` for `on==false`, and `unknown` otherwise. Forward only `unprotected` to the eligibility and roll step. Record `auto` and `visual_status` for diagnostics. A skeleton mismatch affects the mesh only. Use the original event snapshot if the button is optimistic, the mesh is swapping, or another node is now active. [Barrier Protection integration](https://github.com/acepleiades/SceneZOI-Barrier-Protection/blob/v1.0.0/README.md#integration) |
| **13 · Allow planned and unplanned conception** | Check the native pair condition at exposure after verifying both Zois are adults. The condition checks physical reproductive compatibility, the receiver's pregnancy status, household capacity, and interaction context. Use the native condition route in 14. For one eligible target insert an exposure record once per `(saveBranch, instance_id, session_id, participant_id, task.id, completion_index, targetId)`. Store the origin completion key for routed finishes. Record game ticks, the intended genetic partner, frozen intention and agreement, the protection snapshot, one uniform draw `u` in `[0,1)`, and the configured base probability `p0`. With the development default `p0=0.10`, qualify when `u<p0`. Use the saved draw on callbacks and reload. Explicit Avoiding at exposure can lead to an unwanted or conflicted discovery. Save both private motives and what each Zoi actually expressed. A mutual trying agreement or one Zoi's Trying intention influences presentation only. Missing events produce no inferred rolls. Playtest the accumulated chance `1-(1-p0)^n` over n distinct eligible finishes before choosing a release default. |
| **14 · Let inZOI take over** | **Retail check.** Call the pair helper described below with the actual pair and start provenance. Verify its Lua registration, physical-sex mapping, and native rule outcomes against eligible, reversed-role, and ineligible pairs before enabling it. Require `session_ended.result_facts.cleanup_complete==true` before handoff. Order eligible exposures per receiver by simulation tick and event order under one receiver lock. Reacquire the pair and recheck age, condition, `Bio:IsPregnant(false)`, and `CanPregnancyCheckFamilyCount()`. Keep an existing pregnancy. At first implementation try `receiverBio:Pregnancy(actor:GetEntityId())` and compare against native script `Prepare` then `Start`. Verify `GetCurrentPregnancyState()` reached the expected native state and `GetCurrentPartnerGeneticEntityId()` matches the actor. Record an intent to start before the side effect. If interrupted or ambiguous, reconcile against live native state before settling. Retry an unavailable input only up to one in-game day after resolution is due. After a possibly successful native call, retry only if a tested path proves the previous attempt had no effect. Cleanup failure and unverified save recovery leave the outcome unsettled for diagnostics and prevent another blind call. [Pair condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/) · [Bio](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2biocomponent/) · [Pregnancy commands](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-pregnancy/) |
| **15 · Make discovery its own moment** | Leave tests and progression to inZOI. **Retail check.** For the receiving Zoi, trace B2 `interaction.finished` from stock `Toilet01_Use_CheckPregnant_Success` and `Toilet04_Use_CheckPregnant_Success` and their `_Fail` variants, plus any independently verified discovery route. Match the test actor to the receiver, the success branch to a known native state, and the genetic partner to this exposure. Validate that the callback is the actual reveal before marking `knownBy[receiverId]=true`. A hidden `IsPregnant(false)` result, a failed test, or a partner's presence is insufficient to reveal it. Add discovery feedback once and defer it if the game has already delivered an equivalent outcome. [Stock interaction data index](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance-interactions.csv) |
| **16 · Let a Zoi regret a real choice** | After cleanup, evaluate 03 and the delayed reconsideration rule for each Zoi at the first check after ten in-game minutes. Record what they actually decided or experienced, including a refusal, a switch that stuck, a withdrawal, or a non-coital ending. Pick one localized `FB1BuffDetail` and `Buff:AddBuff(buffId, detail, "None")` per phase and Zoi. Use, for example, *Caught Up in It*, *I Wish We Had Waited*, *That Stung*, or *I Meant What I Said*. Discovery can trigger a separate authored moodlet after native knowledge changes. Compute relationship effects independently in 25. [Existing HZoi moodlet calls](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/WitnessNative.lua) |
| **17 · Leave space for the aftermath** | After confirmed discovery, offer a private discussion to the Zoi who knows. NPC follow-up can favor private delivery for `Helper` or `Introvert`, defer while tired, and consider a support contact at directed Friendship `>=30` as a proposed threshold. A controlled Zoi chooses the contact. Prefer native `Co_Pregnancy_NewLifeDiscovery_Partner_01` or `_02` for an eligible spouse, or the native friend/parent route when its conditions pass. The spouse branch depends on family relationship rather than genetic parentage. An unmarried genetic partner outside the existing native routes needs a distinct authored disclosure that validates the speaker, addressee, privacy and fact before marking the addressee as aware. Allow keeping the news private. [Native interaction data](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance-interactions.csv) |
| **18 · Let the Zois speak during the scene** | Use `FB2Script_SpeechBubble.Execute_AddSpeechBubble` with an `FB2ScriptContext` for speaker and partner, `FB1Execute.Command=AddSpeechBubble`, `BaseObject=Self` and an authored localized `S1`. Render one short request and one brief answer per observed beat. Choose lines by expressed motive, reply and timing. If the motive stayed private, choose a line that fits without revealing it. Check playing participant bubbles in retail. Use a panel prompt for player choices or a short caption fallback. Suppress visual prompts where the player cannot see the pair and cancel any stale delayed bubble on navigation or Exit. A private one-time `AddInnerThoughtIcon` can accompany later reconsideration after its visibility is verified. [Native speech bubbles](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addspeechbubble/) |
| **19 · Text later and arrange a conversation** | **Retail check.** At the first allowed check after the follow-up time, offer a neutral check-in or use an authored `CustomMobileMessage` after the Zoi chooses to send it. For a Lua prototype test `MobileMessage:SendCustomMessagePlainText(senderId, receiverId, messageHandle, response, senderSystemId, true)` with `FB1MobileMessageCustomResponse` and the correct character sender binding. Confirm the number, contact history, block handling, display, and response event before autonomous send. Use `(decisionId, senderId, receiverId, template)` once. Give a reply one route to a follow-up, with a separate deduplication key. A generic check-in requires no pregnancy knowledge; a disclosure requires the sender's confirmed discovery and a deliberate disclosure decision. Defer delivery if the addressee is unavailable, preserving the option. [Message data](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/structguide/custommobilemessage/) · [Mobile API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2mobilemessagecomponent/) |
| **20 · Remember choices that changed something** | Reuse native disclosure and birth records where the game already records them. Give a mod memory candidate a concrete owner and key `(decisionId, whoExperiencedIt, memoryKind)`. Qualify only a significant shared agreement or a confirmed discovery or disclosure for that Zoi. **Retail check.** Verify a current authored relationship record route or a suitable use of `FB2MemoryComponent:AddMilestone` with an authored milestone ID. Verify who can see it, reload, and localization. Legacy `AddMemory` paths are deprecated. Until a current path passes, keep feedback in moodlets and conversations. The operational exposure journal is private data. [Memory API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2memorycomponent/) · [Deprecations](https://mod-docs.playinzoi.com/docs/modkit-docs/changelog/0-12-0/changelog/) |
| **21 · Fit the scale of a life-sim day** | Use `inzoi.FB2TimeManager.StaticGetCurrentTicks()` and `600000000` ticks per in-game minute, as in HZoi Gameplay. An example follow-up becomes available at `recordedAt + 120*600000000`, roughly four real minutes at the nominal day rate. Compare against an absolute due tick on game updates and on the next relevant household load. If the clock jumped past a private follow-up, preserve one opportunity. Reset in-memory queues on changing save or rolling the clock back and reload that branch's records. Use active playback time for a scene prompt and the simulation clock for story or kit deadlines. Use native timing for pregnancy and test availability. [Time API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2timemanager/) · [HZoi scheduling example](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/NpcInitiative.lua) |
| **22 · Give the First Aid Kit a new use** | **Retail check.** Add one namespaced interaction bag to the existing `Normal` selection groups for `MedicalKit01` and `MedicalKit02` using `ObjectSelectionSet` append patches. Show or enable it for an adult with an open prior exposure and no known established native pregnancy. Verify a patchable availability condition. Make the finished callback authoritative with `event.entity_id`, `event.target_entity_id`, and `event.interaction_bag_id`. Recheck that the target resolves to a registered kit, the actor is the eligible receiver, the window is still open, and this action instance has not been consumed. If the interaction was queued at the deadline and finished too late, show a normal expiration response. Try an authored self-action or inventory item if both kit variants cannot be patched compatibly. [Append precedent](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/Content/JsonPatch/ObjectSelectionSet_patch.json) · [Selection-set schema](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b1/structs/fb1objectselectionsettablerow/) |
| **23 · Resolve prevention before pregnancy** | **Separate phase.** Keep all qualifying exposures open until `exposedAt + 720*600000000`, a proposed half in-game day. Store the same `u` as in 13. During that window, allow the finished kit action to mark eligible prior exposures for its receiver as treated in one save-scoped operation, keyed by the confirmed native action identity. Any later exposure has its own deadline and draw. At each deadline compare `u` with `p0` or `0.25*p0` after treatment, using 0.25 only as a playtest factor. Eligibility to use the kit and its response depend on the open exposure window, independent of `u`. At the same tick, the deadline check wins and no dose is recorded. Then follow 14 for a settled passing exposure. Any established native pregnancy closes the mod's opportunity without changing its state. The first loop hands off after cleanup without this pending window. |
| **24 · Share techniques with HZoi Gameplay** | HZoi Gameplay can reuse speech, reaction and follow-up patterns from its own encounter events. It can optionally provide stage meanings and origin metadata to Pregnancy. Keep facts, decisions, ownership, and dependencies local to the responsible add-on. Reuse existing native trait and ambition IDs in both mods. |
| **25 · Let a conversation change the relationship** | **First playable.** Settle at most one small native relationship effect per pair and encounter from an actually exchanged line or verified outcome. Use the thresholds below. Choose `Romance` for an intimate negotiation and `Friendship` for a later platonic support interaction. Construct `FB1Execute` with `BaseObject=Self`, `Command=AddRelationship`, `S1=stat`, `S2="None"`, `F1=delta`, and `Prob=1`, then call `inzoi.FB2Script_Relationship.Execute_AddRelationship` with real Self and Target. This is bilateral in HZoi's tested route. Read both directional values before and after and leave purely one-sided regret in a moodlet. Test native constraints, idempotency, and overlap with HZoi's own venue and scene-outcome changes. [HZoi relationship implementation](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/EncounterRelationship.lua) |
| **26 · Let offscreen choices surface naturally** | For a verified NPC-started session that is offscreen, use the same confirmed choices and eligibility checks. Suppress player-facing prompts and announcements. No hidden result should cause early text, a moodlet about pregnancy, or a knowledge flag. Keep native tests, discovery stages, and icons authoritative when the player later controls that Zoi, with optional follow-up only once the relevant Zoi actually knows. Verify the five-roommate pattern with both effective `AllowPregnancy` settings and native played-household eligibility. Record whether inZOI or this add-on started each pregnancy. |

### Native pair and handoff prototype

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

1. Start with 01 and 11–12 in log-only mode. Test the reviewed finish ON
   and OFF, mismatch, missing wearer, a withdrawal or non-coital finish,
   and a multi-Zoi case in which the performer differs from the actor.
2. Prove 13–15 with forced draws on disposable saves, including native
   refusal, full household, existing hidden pregnancy, blocked autonomy,
   selected versus entered climax route, interrupted start, and save
   forks. Exercise in-world discovery and parentage. If retail has no
   suitable save-bound API, evaluate a namespaced hidden native Buff as a
   storage prototype. Release durable journal behavior only after testing
   the fields, branch isolation, and recovery.
3. Implement 02–10, 16, 18, 25, and 26 with the confirmed barrier bridge
   and trusted launcher provenance. Test the three-approach cap and a
   firm no at each beat, hesitation turning into agreement, a late
   withdrawal, pending manual override in Full mode, a sting reversed by
   reassurance, and different outcomes for an observed and offscreen
   session. Force a refusal before a near-ready completion.
4. Expand 17 and 19–20 and test that the wrong Zoi cannot learn the news through
   early feedback, a blocked phone contact, or a shared memory view. Then
   test 22–23 with ordinary kit interactions, fast-forward, multiple
   eligible exposures, and the exact deadline. Abortion remains outside
   the design.

Observe a planned start with different motives, an offscreen surprise,
and a protected encounter with lasting fallout. Ask what somebody chose
and what they did next. Rebalance if rerolls, repetitive prompts, or missed
deadlines are the part they remember.
