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
| **01 · Let playable encounters matter** | A player can direct a SceneZOI encounter, accept one through HZoi Gameplay, or watch two NPCs navigate it. A compatible encounter can have consequences regardless of which animation pack supplies it. Suggest Having a Baby, adoption, and medical conception remain native options. |
| **02 · Try for a Baby Together** | An optional later invitation takes the couple into a playable encounter after both agree. It can make sense for married Zois or uncommitted lovers with an established romantic connection. An ordinary invitation to have sex opens a different question. A Zoi who accepts either invitation can still change their mind during the encounter. |
| **03 · Give each Zoi their own intention** | A player can set **Avoiding**, **Open to it**, or **Trying** for a particular partner. One may see a future together and still want to wait. The other can want a child and feel disappointed without taking it as a rejection of the relationship. An unexpressed intention stays unknown. |
| **04 · Make manual protection changes meaningful** | Turning protection off for the wearer you control reads as that Zoi taking the initiative. Changing a different wearer's setting reads as player direction. The receiving Zoi can respond either way. Both applying and removing protection can matter to the pair. |
| **05 · React when the scene changes the context** | A pair can enter a coital scene unprotected because of how Auto handles the activity. Give them a chance to respond even if neither touched the switch. An automatic change alone carries no social blame. If both prefer the current situation, let the scene carry on. |
| **06 · Ask to use protection** | Either partner can bring it up. An Avoiding Zoi with a strong need to settle things may ask at the first available moment. A shy or tired Zoi may want privacy or a quieter moment. A partner who agrees may leave the encounter feeling listened to. |
| **07 · Ask to remove protection** | A Rulebreaker might take the chance to ask when the mood is good and they know the partner well. That same Zoi may keep protection on with a new partner. A family goal can make a discussion timely. The other Zoi has their own answer and may decline warmly or firmly. |
| **08 · Give a refusal a way forward** | If a partner objects, **Keep it on**, a suitable activity change, or **Stop** can all be satisfying ways out of the decision. **Continue without it** fits when both agree. A Zoi may want to stop outright. A protected or non-coital encounter can still end on a good note. |
| **09 · Respect autonomy and player direction** | A Zoi can bring up protection on their own. While observing an NPC pair, the player can see them negotiate or decide to leave the subject alone. Respect the effective native pregnancy autonomy setting. A directed encounter can still carry risk with that setting off. An NPC request gives the player a decision when a controlled Zoi is involved. |
| **10 · Fit decisions around the encounter** | Ask once at a useful break, or soon after the relevant scene starts. A compact choice in Scene Mode can be answered in context. A longer conversation belongs before or after playback. Skip routine exchanges and let a different encounter or an explicit player request reopen the subject. |
| **11 · Make the actual finish matter** | A pregnancy attempt follows a supported internal vaginal finish. Withdrawing, changing to a non-coital activity before finishing, or stopping can still produce a story about a decision. In a multi-Zoi scene, the directed action identifies the Zois who could become genetic parents. |
| **12 · Follow committed protection** | Protection that the game has committed for the actor at the finish prevents a roll. This still works when an incompatible skeleton leaves the original attachment visible. A quick toggle while the appearance updates resolves according to the committed state at that instant. |
| **13 · Allow planned and unplanned conception** | Both Zois can try and come away without a pregnancy. An encounter can also lead to an unexpected or unwanted pregnancy, including when the receiving Zoi had wanted to avoid one. Attraction and personality change how the partners experience the events. |
| **14 · Let inZOI take over** | Once the scene restores the Zois and settles its outcome, native gameplay handles the pregnancy. A pregnancy the game already started keeps its own history and parentage. A scene involving several possible partners can start at most one pregnancy for a given Zoi. |
| **15 · Make discovery its own moment** | The receiving Zoi learns through the native pregnancy-test flow. The encounter can end with uncertainty and the household can carry on while the player follows the story. The other partner learns through a separate disclosure. |
| **16 · Give each Zoi a reaction** | *Glad We Talked* can follow a respected boundary. *Second Thoughts* can follow an unprotected decision even if the pair then changes activity. *Not What I Planned* fits discovery after an Avoiding intention. Two Zois can feel differently about the same event. |
| **17 · Talk privately or ask for support** | After discovery a Zoi can decide whom to tell, take time to think, or approach a trusted friend or family member. An uncommitted genetic parent can still matter to the story. A close relationship can make discussion feel safe. Disclosing the news need never award Romance automatically. |
| **18 · Use brief speech and thoughts** | A localized question can express an immediate request. A one-time thought icon can show mixed feelings at a key moment. Ordinary encounters rarely need either. A private worry belongs to the Zoi experiencing it. |
| **19 · Text later and arrange a conversation** | One Zoi can check in after awkward timing or ask to talk privately. After discovery, the Zoi who knows can choose to share the news instead. A reply can suggest meeting in person. Quiet time, switching households, and fast-forward should leave important follow-ups available. |
| **20 · Remember exceptional moments** | A rare shared decision or a significant disclosure can stay in the relevant Zoi's history. Native pregnancy and birth milestones tell the rest of the story. Observers should have reasons to remember what the couple did, even when nobody conceived. |
| **21 · Fit the scale of a life-sim day** | Decisions stay brief enough for the encounter. Later opportunities use in-game hours so an ordinary day can take the household from a decision to a follow-up. Players can pause, sleep, speed through a day, or watch another household without losing a private conversation. |
| **22 · Give the First Aid Kit a new use** | A later feature offers **Take Emergency Contraception** to a Zoi with a recent qualifying exposure. Use the familiar wall or countertop kit. The option and its time window help the player decide while there is still a choice. |
| **23 · Resolve prevention before pregnancy** | The kit acts on eligible exposures that have already happened. A later encounter carries its own risk. The decision remains meaningful even when the earlier encounter would have led to no pregnancy. Native pregnancy takes over once it has begun. |
| **24 · Share techniques with HZoi Gameplay** | The optional launcher can use the same design for its own speech, texts, thoughts, or memories. Across both mods, a Zoi's existing personality and goals give new situations more texture. Players can continue building around the native traits and ambitions they already use. |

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
  IDs for Rulebreaker, Recluse, Sentinel, and Charmer are `Cooperator`,
  `Helper`, `Risk-averse`, and `Romantic`. Also read `Perfectionist` and the
  existing `Introvert` characteristic. Individual rules below use these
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
  For `Helper` or `Introvert`, defer optional removal proposals when
  privacy is unverified. An urgent request for protection can use a
  discreet panel response in any venue.
  [Ambition API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2ambitioncomponent/) · [Ambition query](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/cli/ambition/ambition-get/)
- **Ask to use.** With protection OFF, an explicit Avoiding intention is
  enough to raise a boundary. Otherwise calculate
  `2*RiskAverse + Perfectionist + unfamiliar + negative`. At `>=2` offer
  a request to use protection. A partner can agree to keep it on and
  continue, propose a suitable activity, or stop. Make protected
  continuation the NPC default when both want to continue.
- **Ask to remove.** With protection ON, skip when Avoiding. After the
  timing and privacy checks, calculate
  `stance + closeness + 2*Cooperator + Romantic + positive + familyContext - 2*unfamiliar - 2*RiskAverse - negative`,
  where stance for Trying/Open/Unknown is `2/0/-1`. Offer a proposal at
  `>=4`. This score may start a conversation. It has no effect on protection
  itself.
- **Respond to removal or starting OFF.** A controlled Zoi answers
  explicitly. An NPC who is Avoiding declines, and an NPC who is Unknown
  defaults to keeping or requesting protection. For Open or Trying,
  calculate `stance + closeness + positive - 2*RiskAverse - unfamiliar - negative`.
  Agree to this request at `>=2`, provided the situation is known and there
  is no current boundary. Recheck both participants before changing
  protection. At a firm refusal, ask nothing further until a new encounter
  or a deliberate player request.
- **Choose a reaction.** Start with the concrete decision. A respected
  boundary gives `Calm` or `Touched`. After an agreed unprotected decision, add
  `Uneasy` when `2*RiskAverse + Perfectionist + negative >= 2`, or
  `Excited` to an eligible `Cooperator` if that Zoi has positive tendency
  and no concern won. Keep disappointment for a Trying Zoi whose proposal
  was declined separate from their partner's relief. Normalize context per
  Zoi and award at most one authored moodlet for that decision. This ranking
  affects feedback only.

### Worked decisions

- **Rulebreaker asks; Sentinel declines.** A has `Cooperator`, is
  Open, reads Romance 66 toward B, and has Positive tendency. The removal
  score is `0 + 2 + 2 + 1 = 5`. B has `Risk-averse`, reads Romance 54
  toward A, and is Avoiding. B declines without a score. If A honors the
  answer and they continue protected, B can get *Glad We Talked*. If A's
  Romance were 12 toward a new partner, A would score `0 + 0 + 2 + 1 - 2 = 1`
  and would leave protection in place.
- **Two uncommitted lovers agree; one second-guesses it.** Two NPCs have
  Romance 66 and 62 in their own directions, are Open, and are in neutral
  moods. A has `Cooperator` and asks at score `4`. B has `Perfectionist`
  and is comfortable answering yes at score `2`. If B was already
  Negative at the decision, B would instead score `1` and keep protection.
  If B becomes worried only after agreeing, B can get *Second Thoughts*
  at a later reflection point. The stored answer remains the answer
  they gave. If neither completes an eligible finish, there is no exposure.
- **Wanted and unwanted outcomes share the same draw.** In two otherwise
  eligible directed encounters, one receiving Zoi had said Trying and the
  other Avoiding. With protection confirmed OFF at the reviewed finish
  and a development test draw of `0.06`, a starting odds value of `0.10`
  qualifies both for the same handoff. Their discovery reactions can differ.
  An explicit refusal still prevents an NPC negotiation from agreeing to
  removal. Only an actual qualifying finish can create either exposure.

## Concrete Lua algorithms

An **existing** surface can be used as written against the cited API.
A **retail check** is a proof to run before enabling the corresponding
effect. An **integration** needs an owner or launcher change. In particular,
the ability to see a policy and the authority to change it belong to
different clients.

| Idea | Algorithm |
| --- | --- |
| **01 · Let playable encounters matter** | Register a SceneZOI SDK subscriber with `scope="all"`. Observe `session_started`, `node_entered`, `task_completed` and `session_ended`. Scope runtime state by `instance_id` and `session_id`. Attach to manual starts and any add-on start. Qualify a pack through `Client.data(event, namespace)` or a version-pinned reviewed finish map. Native vanilla breeding interaction bags do not feed this observer. Log qualification until the relevant native handoff and provenance are proven. [SDK event and authored-data contracts](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md) |
| **02 · Try for a Baby Together** | **Integration.** Add a separate namespaced native interaction and use HZoi Gameplay's invitation and venue flow with an explicit accepted response. Offer it at the initiator's Romance `>=50` for non-spouses or Family `>=10` for spouses. The recipient uses their own values, emotion, and saved intention. A controlled recipient chooses. An NPC with Trying can accept at the response threshold, Open can accept at the stronger closeness band and response threshold, and Avoiding or Unknown declines the planned attempt. Acceptance records a session-local agreement, then starts one SceneZOI session with verified launcher provenance in `addon_context`. Leave protection active until the relevant pair agrees to change it. A refusal, route failure, or change of mind cancels the planned intent for that session. Process actual exposure through 11–14 only. [HZoi invitation and venue design](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/encounter-design.md) |
| **03 · Give each Zoi their own intention** | Store an explicit directed value in the save-backed pair record, modified through an owned option for the selected Zoi. Check the actor and target IDs on write. An NPC can agree or decline one request without changing either standing value. Review the planned agreement again on a changed scene or express withdrawal. On qualifying exposure, freeze the receiving Zoi's standing intention and any current mutual trying agreement in the decision record. Later edits affect future decisions. Keep Ambition and Romance outside the stored intention. |
| **04 · Make manual protection changes meaningful** | Compare committed copies of `participant_policies["barrier_protection.external"]` by wearer. A requested visual update can be pending. Confirm the new value through an event carrying the committed row, typically `appearance_changed`, or a confirmed control update when no appearance change was needed. **Integration.** Require an owner-provided request ID and source for intentional changes. For a manual source, capture the possession ID at the request via `inzoi.FB2ControllerSystem.GetPossessEntityId()`. If it equals the wearer, use the wearer's initiative wording. Otherwise use direction wording. Without provenance show the new state neutrally. Attribute a partner reaction only when the directed action identifies them. |
| **05 · React when the scene changes the context** | On a ready `node_entered`, use `Client.actions` to find directed coital pairs and read their current policy rows. Ignore unready or stale snapshots. If protection is OFF and no pair decision is already open, evaluate the ask-to-use and starting-OFF response rules for the pair. With Auto enabled, an owner-confirmed automatic change is new scene context. A missing origin changes the text to neutral. A missing policy row closes the protection prompt as unavailable. Debounce by pair and session so repeated entry events or a rapid Auto cycle cannot manufacture requests. |
| **06 · Ask to use protection** | With confirmed OFF, evaluate ask-to-use for both directions. An explicit boundary outranks a soft request. If tied, select the Zoi who has not already spoken, then sort by entity ID for stable replay. For a controlled participant offer the appropriate panel choice. For an NPC pair that both choose protected continuation, request ON from the Barrier Protection owner and wait for the committed ON row. Without the bridge, show the choice and let the player use the existing switch. If the state stays OFF after a firm objection, use the alternatives in 08. |
| **07 · Ask to remove protection** | With confirmed ON, evaluate ask-to-remove for each Zoi and use one request with a unique key. Freeze the selected score and read the reply from the other Zoi's directed snapshot or the player's button. At commit, recheck the session, revision, pair, wearer, effective autonomy setting where applicable, current policy, and the agreed change. **Integration.** Send `decisionId`, host/session/revision, pair, wearer and expected/desired ON values to the Barrier Protection owner. The owner rejects stale or duplicate requests and preserves manual precedence. If a controlled wearer is involved, the player's decision or switch is required. Existing `set_participant_policy` only grants writes to the registered policy owner. |
| **08 · Give a refusal a way forward** | Use SceneZOI `get_navigation` to discover live routes, then offer a different activity only if reviewed actions for that route establish it is suitable. A bystander observer leaves route selection to the player, or a cooperating session creator may navigate after the choice. Offer Stop through approved `interrupt` and `request_stop` only after an explicit stop or an opted-in, verified NPC boundary that requires ending. A guaranteed veto before unprotected activity needs a launcher pre-entry agreement or an owner hold on the change. The post-entry observer alone cannot guarantee it. Prototype that case with a nearly full meter. [SceneZOI add-on operations](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md) |
| **09 · Respect autonomy and player direction** | **Integration.** Verify the manual starter. Require trusted launchers to record `player` or `autonomy` provenance, initiator, and request identity in `addon_context`. HZoi Gameplay's current background choice alone is insufficient unless passed out by the launcher. For autonomous initiation require the mod's opt-in, `ResolveToggleOption(initiator, AutonomyEnable)`, and `ResolveToggleOption(zoi, AllowPregnancy)` for both participants from `inzoi.getB2Manager("FB2AutonomyOptionManager")` using the native `EB1AutonomyOptionType` values. Recheck before applying a negotiated change or starting pregnancy. Preserve `EB1InteractionPlayReason.Autonomy` in the native condition and honor the played-household restriction if the retail check confirms it applies. Try the reported uncommitted-roommates case and an inactive household. Unknown provenance can record evidence without starting a pregnancy. A verified player start follows player rules even if native autonomy is off. [Autonomy resolver](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2autonomyoptionmanager/) · [Native pair condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/) |
| **10 · Fit decisions around the encounter** | Register for `panel` and use `set_panel_action` on the focused, ready session. Associate ordinary buttons with `decisionId` and accept `panel_action_clicked` only for that decision's `session_id`, action ID, revision, and participant pair. Keep one optional prompt per unordered pair per session, with an explicit player reopen. Pending changes clear panel actions and holds on confirmation, refusal, navigation, Exit, lost participants, or timeout. **Retail check.** For a live pending decision, `set_task_controls` with `completion_hold=true` on the acting Zoi's `excitement` task can block completion during a short request. Start at six seconds of active playback, clear only this add-on's hold, and rely on the host lease as a crash backstop. The hold needs `tasks` and a ready scene. Test pause and release races before relying on it. [Panel actions and task controls](https://github.com/acepleiades/SceneZOI/blob/main/docs/addon-controls.md) |
| **11 · Make the actual finish matter** | For the reviewed HZoi build, accept `event.name=="task_completed"`, `event.task.id=="excitement"`, and an approved in-place internal finish at `event.node_id=="hzoi.standing_rear"`. From `Client.actions(event, event.participant_id)` keep `action.type=="vaginal_sex"` where `action.actor==event.participant_id`; require a distinct target and deduplicate by target ID. `performer` assigns animation movement. Withdrawal, non-coital completions, incomplete routes, and unspecified finishes produce no exposure. A later authored route correlates `task_route_selected.task_route` source revision, `participant_id`, `task_id`, `completion_index`, and target node to a matching `node_entered` or `transition_completed` at the verified finish. It gets protection from that later event. A frame-specific finish waits for a reliable signal. [SceneZOI events](https://github.com/acepleiades/SceneZOI/blob/main/docs/addons.md#events) |
| **12 · Follow committed protection** | At the verified finish read `event.participant_policies["barrier_protection.external"].participants[tostring(actorId)]`. Emit `protected` for `on==true`, `unprotected` for `on==false`, and `unknown` otherwise. Forward only `unprotected` to the eligibility and roll step. Record `auto` and `visual_status` for diagnostics. A skeleton mismatch affects the mesh only. Use the original event snapshot if the button is optimistic, the mesh is swapping, or another node is now active. [Barrier Protection integration](https://github.com/acepleiades/SceneZOI-Barrier-Protection/blob/v1.0.0/README.md#integration) |
| **13 · Allow planned and unplanned conception** | Check the native pair condition at exposure after verifying both Zois are adults. The condition checks physical reproductive compatibility, the receiver's pregnancy status, household capacity, and interaction context. Use the native condition route in 14. For one eligible target insert an exposure record once per `(saveBranch, instance_id, session_id, participant_id, task.id, completion_index, targetId)`. Store the origin completion key for routed finishes. Record game ticks, the intended genetic partner, frozen intention and agreement, the protection snapshot, one uniform draw `u` in `[0,1)`, and the configured base probability `p0`. With the development default `p0=0.10`, qualify when `u<p0`. Use the saved draw on callbacks and reload. Explicit Avoiding at exposure can classify the later discovery as unwanted. A mutual trying agreement or Trying intention is per Zoi and influences reaction only. Missing events produce no inferred rolls. Playtest the accumulated chance `1-(1-p0)^n` over n distinct eligible finishes before choosing a release default. |
| **14 · Let inZOI take over** | **Retail check.** Call the pair helper described below with the actual pair and start provenance. Verify its Lua registration, physical-sex mapping, and native rule outcomes against eligible, reversed-role, and ineligible pairs before enabling it. Require `session_ended.result_facts.cleanup_complete==true` before handoff. Order eligible exposures per receiver by simulation tick and event order under one receiver lock. Reacquire the pair and recheck age, condition, `Bio:IsPregnant(false)`, and `CanPregnancyCheckFamilyCount()`. Keep an existing pregnancy. At first implementation try `receiverBio:Pregnancy(actor:GetEntityId())` and compare against native script `Prepare` then `Start`. Verify `GetCurrentPregnancyState()` reached the expected native state and `GetCurrentPartnerGeneticEntityId()` matches the actor. Record an intent to start before the side effect. If interrupted or ambiguous, reconcile against live native state before settling. Retry an unavailable input only up to one in-game day after resolution is due. After a possibly successful native call, retry only if a tested path proves the previous attempt had no effect. Cleanup failure and unverified save recovery leave the outcome unsettled for diagnostics and prevent another blind call. [Pair condition](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-condition/cond-canpregnancy/) · [Bio](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2biocomponent/) · [Pregnancy commands](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-pregnancy/) |
| **15 · Make discovery its own moment** | Leave tests and progression to inZOI. **Retail check.** For the receiving Zoi, trace B2 `interaction.finished` from stock `Toilet01_Use_CheckPregnant_Success` and `Toilet04_Use_CheckPregnant_Success` and their `_Fail` variants, plus any independently verified discovery route. Match the test actor to the receiver, the success branch to a known native state, and the genetic partner to this exposure. Validate that the callback is the actual reveal before marking `knownBy[receiverId]=true`. A hidden `IsPregnant(false)` result, a failed test, or a partner's presence is insufficient to reveal it. Add discovery feedback once and defer it if the game has already delivered an equivalent outcome. [Stock interaction data index](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance-interactions.csv) |
| **16 · Give each Zoi a reaction** | From committed decision facts or confirmed discovery choose one authored namespaced Buff row per Zoi and decision. E.g. honored boundary → *Glad We Talked* (`Calm` or `Touched`); unprotected decision plus a concern score `>=2` → *Second Thoughts* (`Uneasy`); discovery following explicit Avoiding → *Not What I Planned* (`Uneasy` or `Sad`, according to current tendency); Trying plus positive discovery → an optional positive moodlet if a native equivalent did not fire. Open or unknown can use neutral follow-up. Apply through `zoi:GetComponent(inzoi.EB2ComponentType.Buff):AddBuff(buffId, detail, "None")` with `inzoi.FB1BuffDetail()` and a real `detail.Initiator`. Allow one optional reflection point if the same Zoi did not receive a decision moodlet and is worried after the encounter. At most one per decision plus one per separate discovery. Use no automatic Romance reward and no premature reaction to the hidden draw. [Buff API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2buffcomponent/) · [Native moodlet implementation](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/WitnessNative.lua) |
| **17 · Talk privately or ask for support** | After confirmed discovery, offer a private discussion to the Zoi who knows. NPC follow-up can favor private delivery for `Helper` or `Introvert`, defer while tired, and consider a support contact at directed Friendship `>=30` as a proposed threshold. A controlled Zoi chooses the contact. Prefer native `Co_Pregnancy_NewLifeDiscovery_Partner_01` or `_02` for an eligible spouse, or the native friend/parent route when its conditions pass. The spouse branch depends on family relationship rather than genetic parentage. An unmarried genetic partner outside the existing native routes needs a distinct authored disclosure that validates the speaker, addressee, privacy and fact before marking the addressee as aware. Allow keeping the news private. [Native interaction data](https://github.com/acepleiades/HZoi-Gameplay/blob/main/docs/inzoi-romance-interactions.csv) |
| **18 · Use brief speech and thoughts** | Use localized IDs in an `inzoi.FB1Execute()` with `Command=inzoi.EB1ExecuteType.AddSpeechBubble`, `BaseObject=inzoi.EB1BaseObject.Self` and `S1` set to the authored entry. Call `inzoi.FB2Script_SpeechBubble.Execute_AddSpeechBubble(context, command)` following HZoi's actual call. Try `AddInnerThoughtIcon` with a one-time icon and short duration, only after validating attachment and visibility during playback. Use an owned panel label during Scene Mode if bubbles interfere. Deduplicate by decision and Zoi. Use a generic private thought only where the intended audience is safe. No custom urge data or shelf injection. [Speech](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addspeechbubble/) · [Thought icons](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/script-execution/exec-addinnerthoughticon/) |
| **19 · Text later and arrange a conversation** | **Retail check.** At the first allowed check after the follow-up time, offer a neutral check-in or use an authored `CustomMobileMessage` after the Zoi chooses to send it. For a Lua prototype test `MobileMessage:SendCustomMessagePlainText(senderId, receiverId, messageHandle, response, senderSystemId, true)` with `FB1MobileMessageCustomResponse` and the correct character sender binding. Confirm the number, contact history, block handling, display, and response event before autonomous send. Use `(decisionId, senderId, receiverId, template)` once. Give a reply one route to a follow-up, with a separate deduplication key. A generic check-in requires no pregnancy knowledge; a disclosure requires the sender's confirmed discovery and a deliberate disclosure decision. Defer delivery if the addressee is unavailable, preserving the option. [Message data](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/structguide/custommobilemessage/) · [Mobile API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2mobilemessagecomponent/) |
| **20 · Remember exceptional moments** | Reuse native disclosure and birth records where the game already records them. Give a mod memory candidate a concrete owner and key `(decisionId, whoExperiencedIt, memoryKind)`. Qualify only a significant shared agreement or a confirmed discovery or disclosure for that Zoi. **Retail check.** Verify a current authored relationship record route or a suitable use of `FB2MemoryComponent:AddMilestone` with an authored milestone ID. Verify who can see it, reload, and localization. Legacy `AddMemory` paths are deprecated. Until a current path passes, keep feedback in moodlets and conversations. The operational exposure journal is private data. [Memory API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/components/fb2memorycomponent/) · [Deprecations](https://mod-docs.playinzoi.com/docs/modkit-docs/changelog/0-12-0/changelog/) |
| **21 · Fit the scale of a life-sim day** | Use `inzoi.FB2TimeManager.StaticGetCurrentTicks()` and `600000000` ticks per in-game minute, as in HZoi Gameplay. An example follow-up becomes available at `recordedAt + 120*600000000`, roughly four real minutes at the nominal day rate. Compare against an absolute due tick on game updates and on the next relevant household load. If the clock jumped past a private follow-up, preserve one opportunity. Reset in-memory queues on changing save or rolling the clock back and reload that branch's records. Use active playback time for a scene prompt and the simulation clock for story or kit deadlines. Use native timing for pregnancy and test availability. [Time API](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b2/systems/fb2timemanager/) · [HZoi scheduling example](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/lua/B2/NpcInitiative.lua) |
| **22 · Give the First Aid Kit a new use** | **Retail check.** Add one namespaced interaction bag to the existing `Normal` selection groups for `MedicalKit01` and `MedicalKit02` using `ObjectSelectionSet` append patches. Show or enable it for an adult with an open prior exposure and no known established native pregnancy. Verify a patchable availability condition. Make the finished callback authoritative with `event.entity_id`, `event.target_entity_id`, and `event.interaction_bag_id`. Recheck that the target resolves to a registered kit, the actor is the eligible receiver, the window is still open, and this action instance has not been consumed. If the interaction was queued at the deadline and finished too late, show a normal expiration response. Try an authored self-action or inventory item if both kit variants cannot be patched compatibly. [Append precedent](https://github.com/acepleiades/HZoi-Gameplay/blob/main/prototype/queen-bed/HZoiGameplay_4BD2AC16/Content/JsonPatch/ObjectSelectionSet_patch.json) · [Selection-set schema](https://mod-docs.playinzoi.com/docs/modkit-docs/wiki/luaapi/b1/structs/fb1objectselectionsettablerow/) |
| **23 · Resolve prevention before pregnancy** | **Separate phase.** Keep all qualifying exposures open until `exposedAt + 720*600000000`, a proposed half in-game day. Store the same `u` as in 13. During that window, allow the finished kit action to mark eligible prior exposures for its receiver as treated in one save-scoped operation, keyed by the confirmed native action identity. Any later exposure has its own deadline and draw. At each deadline compare `u` with `p0` or `0.25*p0` after treatment, using 0.25 only as a playtest factor. Eligibility to use the kit and its response depend on the open exposure window, independent of `u`. At the same tick, the deadline check wins and no dose is recorded. Then follow 14 for a settled passing exposure. Any established native pregnancy closes the mod's opportunity without changing its state. The first loop hands off after cleanup without this pending window. |
| **24 · Share techniques with HZoi Gameplay** | Let HZoi Gameplay use its own encounter results to select a localized buff, an icon, a check-in, or a tested native record. Keep gameplay triggers in the owning mod and use the same native B2 inputs and one-feedback-per-event rules. A later shared interface can take an experienced event, owner, optional partner and localization ID. It should need no exposure ledger and require no Pregnancy install for ordinary HZoi Gameplay outcomes. Continue to read stock traits and ambitions so other mods can act on the same character data. |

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
3. Implement 03, 05, and 16 for variety with current state reads. Add
   02, 04, and 06–10 with trusted provenance and the confirmed barrier
   bridge. Exercise simultaneous clicks, Auto navigation, quick Exit, and
   NPC/player ownership changes. Verify a refusal before a near-ready
   completion.
4. Add 17–20 and test that the wrong Zoi cannot learn the news through
   early feedback, a blocked phone contact, or a shared memory view. Then
   test 22–23 with ordinary kit interactions, fast-forward, multiple
   eligible exposures, and the exact deadline. Abortion remains outside
   the design.

Try a planned case, an unexpected case, and a protected encounter with a
meaningful response. Ask the player what somebody chose and what they did
next. Rebalance if rerolls, repetitive prompts, or missed deadlines are the
part they remember.
