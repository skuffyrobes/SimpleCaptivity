Scriptname SC_CaptivityQuestScript extends Quest

Faction Property SC_CaptiveFaction Auto
Faction[] Property SC_CaptorFactions Auto
GlobalVariable Property SC_IsPlayerCaptive Auto
GlobalVariable Property SC_CaptivityMinutes Auto
GlobalVariable Property SC_EscapeAttemptChance Auto
ObjectReference Property SC_HiddenGearChestRef Auto
Static Property XMarker Auto

Float Property FollowerWatchMaxSeconds = 30.0 Auto
Float Property FollowerPollInterval = 0.5 Auto
Float Property CombatScanRadius = 3500.0 Auto
Float Property TetherCooldownSeconds = 2.0 Auto
Float Property AttackEventCooldownSeconds = 1.5 Auto
Float LastAttackEventTime = 0.0

Message Property SC_Msg_CaptivityStart Auto
Message Property SC_Msg_CaptivityExpired Auto
Message Property SC_Msg_TetherDragBack Auto
Message Property SC_Msg_CaptivityEnd Auto

String Property EVENT_ON_STATE_CHANGED = "SimpleCaptivity_OnStateChanged" AutoReadOnly
String Property EVENT_ON_CHEST_OPENED = "SimpleCaptivity_OnChestOpened" AutoReadOnly
String Property EVENT_ON_FAILED_PICKPOCKET = "SimpleCaptivity_OnFailedPickpocket" AutoReadOnly
String Property EVENT_ON_CAPTOR_ATTACKED = "SimpleCaptivity_OnCaptorAttacked" AutoReadOnly

String Property ARG_CAPTURED = "Captured" AutoReadOnly
String Property ARG_ESCAPE_FAILED = "EscapeFailed" AutoReadOnly
String Property ARG_ESCAPED = "Escaped" AutoReadOnly

Float Property VAL_CAPTURED = 1.0 AutoReadOnly
Float Property VAL_ESCAPED = 0.0 AutoReadOnly
Float Property VAL_ESCAPE_FAILED = 2.0 AutoReadOnly
Float Property VAL_FAILED_PICKPOCKET = 4.0 AutoReadOnly
Float Property VAL_ON_CAPTOR_ATTACK = 6.0 AutoReadOnly
Float Property VAL_ON_CHEST_OPEN = 7.0 AutoReadOnly

Bool CanEscape = False
Bool IsTethering = False
Bool HasExpiredTimer = False
Bool IsWatchingFollower = False
Bool IsPlayerKneeling = False
Bool IsEndingCaptivity = False

Bool CaptivityTimerInitialized = False
Float CaptivitySecondsRemaining = 0.0
Float LastCaptivityUpdateRealTime = 0.0
Float FollowerWatchStartTime = 0.0
Float LastTetherRealTime = 0.0

ObjectReference CaptureAnchor

; ---------------------------------------------------------------------------
; Lifecycle & State Reconciliation
; ---------------------------------------------------------------------------

Event OnInit()
	Debug.Trace("[SimpleCaptivity] OnInit fired")
	ResetTemporaryStandoffState(Game.GetPlayer(), False)
	EnsureConsequencesEnabled()
	ReconcileCaptiveState("OnInit")
EndEvent

Function OnSaveLoaded()
	Debug.Trace("[SimpleCaptivity] OnSaveLoaded fired")
	Actor PlayerRef = Game.GetPlayer()
	If IsPlayerKneeling || IsWatchingFollower
		Debug.Trace("[SimpleCaptivity] Clearing stuck kneeling/follower watch state on save load")
		ResetTemporaryStandoffState(PlayerRef, True)
	EndIf
	EnsureConsequencesEnabled()
	ReconcileCaptiveState("OnSaveLoaded")
EndFunction

Function EnsureConsequencesEnabled()
	Debug.Trace("[SimpleCaptivity] EnsureConsequencesEnabled: IsConsequenceDisabled=" + Acheron.IsConsequenceDisabled())
	If Acheron.IsConsequenceDisabled()
		Acheron.DisableConsequence(False)
		Debug.Trace("[SimpleCaptivity] Cleared Acheron consequence disable flag")
	EndIf
EndFunction

Function ReconcileCaptiveState(String asSource)
	If SC_IsPlayerCaptive == None
		Debug.Trace("[SimpleCaptivity] " + asSource + " WARNING: SC_IsPlayerCaptive is None")
		Return
	EndIf

	Int CaptiveState = SC_IsPlayerCaptive.GetValueInt()
	Debug.Trace("[SimpleCaptivity] " + asSource + " reconciling state; captive=" + CaptiveState + " CanEscape=" + CanEscape)

	IsTethering = False
	IsEndingCaptivity = False

	If CaptiveState != 0
		Game.EnableFastTravel(CanEscape)
		If !CanEscape && !HasExpiredTimer
			If !CaptivityTimerInitialized
				CaptivitySecondsRemaining = GetCaptivityDurationSeconds()
				CaptivityTimerInitialized = True
				Debug.Trace("[SimpleCaptivity] Initialized captivity timer for an existing save")
			EndIf
			LastCaptivityUpdateRealTime = Utility.GetCurrentRealTime()
			UnregisterForUpdate()
			RegisterForSingleUpdate(0.5)
		EndIf
	ElseIf IsWatchingFollower
		RegisterForSingleUpdate(FollowerPollInterval)
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; Quest Stage & Combat Proximity Checks
; ---------------------------------------------------------------------------

Function HandleStageZero()
	Debug.Trace("[SimpleCaptivity] Handling quest stage 0")
	If SC_IsPlayerCaptive == None
		Debug.Trace("[SimpleCaptivity] Cannot handle quest stage 0: SC_IsPlayerCaptive is None", 2)
		Return
	EndIf

	If SC_IsPlayerCaptive.GetValueInt() != 0 || IsEndingCaptivity
		Return
	EndIf

	If IsWatchingFollower
		Debug.Trace("[SimpleCaptivity] Stage 0 ignored; already watching follower standoff")
		Return
	EndIf

	Actor PlayerRef = Game.GetPlayer()

	If !HasEligibleCaptorNearPlayer(PlayerRef)
		Debug.Trace("[SimpleCaptivity] Stage 0 skipped; no nearby hostile belongs to an eligible captor faction")
		If Acheron.IsDefeated(PlayerRef)
			Quest DefaultQuest = Game.GetFormFromFile(0x805, "Acheron.esm") as Quest
			Bool DefaultStarted = False
			If DefaultQuest != None
				DefaultStarted = DefaultQuest.Start()
			EndIf
			If DefaultStarted
				Debug.Trace("[SimpleCaptivity] Started Acheron's default consequence")
			Else
				Debug.Trace("[SimpleCaptivity] Could not start Acheron's default consequence; rescuing player", 2)
				Acheron.RescueActor(PlayerRef, True)
			EndIf
		ElseIf Acheron.IsPacified(PlayerRef)
			Acheron.ReleaseActor(PlayerRef)
		EndIf
		EnsureConsequencesEnabled()
		Self.Stop()
		Return
	EndIf

	If HasFightingTeammateNearPlayer(PlayerRef) && HasHostileCombatNearPlayer(PlayerRef)
		BeginFollowerStandoff(PlayerRef)
	Else
		StartCaptivity()
	EndIf
EndFunction

Bool Function HasEligibleCaptorNearPlayer(Actor akPlayer)
	If akPlayer == None
		Return False
	EndIf

	If SC_CaptorFactions.Length == 0
		Return False
	EndIf

	Int Attempts = 0
	While Attempts < 50
		Actor Nearby = Game.FindRandomActorFromRef(akPlayer, CombatScanRadius)
		If Nearby != None && Nearby != akPlayer && !Nearby.IsDead() && !Nearby.IsPlayerTeammate()
			If Nearby.IsInCombat() || Nearby.IsHostileToActor(akPlayer)
				If IsActorInCaptorFaction(Nearby)
					Return True
				EndIf
			EndIf
		EndIf
		Attempts += 1
	EndWhile

	Return False
EndFunction

Bool Function IsActorInCaptorFaction(Actor akActor)
	If akActor == None
		Return False
	EndIf

	If SC_CaptorFactions.Length == 0
		Return False
	EndIf

	Int i = 0
	While i < SC_CaptorFactions.Length
		Faction CandidateFaction = SC_CaptorFactions[i]
		If CandidateFaction != None && akActor.IsInFaction(CandidateFaction)
			Return True
		EndIf
		i += 1
	EndWhile

	Return False
EndFunction

Bool Function HasFightingTeammateNearPlayer(Actor akPlayer)
	If akPlayer == None
		Return False
	EndIf

	Int Attempts = 0
	While Attempts < 50
		Actor Candidate = Game.FindRandomActorFromRef(akPlayer, CombatScanRadius)
		If Candidate != None && Candidate != akPlayer && !Candidate.IsDead() && !Candidate.IsBleedingOut() && Candidate.IsPlayerTeammate()
			If Candidate.IsInCombat()
				Return True
			EndIf
		EndIf
		Attempts += 1
	EndWhile

	Return False
EndFunction

Bool Function HasHostileCombatNearPlayer(Actor akPlayer)
	If akPlayer == None
		Return False
	EndIf

	Int Attempts = 0
	While Attempts < 50
		Actor Nearby = Game.FindRandomActorFromRef(akPlayer, CombatScanRadius)
		If Nearby != None && Nearby != akPlayer && !Nearby.IsDead() && !Nearby.IsPlayerTeammate()
			If Nearby.IsInCombat() || Nearby.IsHostileToActor(akPlayer)
				Return True
			EndIf
		EndIf
		Attempts += 1
	EndWhile

	Return False
EndFunction

; ---------------------------------------------------------------------------
; Follower Standoff & Kneel State
; ---------------------------------------------------------------------------

Function BeginFollowerStandoff(Actor akPlayer)
	Debug.Trace("[SimpleCaptivity] BeginFollowerStandoff: player kneeling while allies fight")
	IsWatchingFollower = True
	FollowerWatchStartTime = Utility.GetCurrentRealTime()
	StartPlayerKneel(akPlayer)
	RegisterForSingleUpdate(FollowerPollInterval)
EndFunction

Function StartPlayerKneel(Actor akPlayer)
	If akPlayer == None
		Debug.Trace("[SimpleCaptivity] StartPlayerKneel skipped: player reference is None")
		Return
	EndIf

	If IsPlayerKneeling
		Debug.Trace("[SimpleCaptivity] StartPlayerKneel skipped: player is already kneeling")
		Return
	EndIf

	IsPlayerKneeling = True
	Game.DisablePlayerControls(True, True, False, True, False, True, True, False, 0)
	akPlayer.SetGhost(True)
	Debug.SendAnimationEvent(akPlayer, "BleedOutStart")
	Debug.Trace("[SimpleCaptivity] Player kneel animation started")
EndFunction

Function StopPlayerKneel(Actor akPlayer)
	If akPlayer == None
		IsPlayerKneeling = False
		Return
	EndIf

	If IsPlayerKneeling
		Debug.SendAnimationEvent(akPlayer, "BleedOutStop")
		akPlayer.SetGhost(False)
		Game.EnablePlayerControls()
		IsPlayerKneeling = False
		Debug.Trace("[SimpleCaptivity] Player kneel animation stopped")
	Else
		akPlayer.SetGhost(False)
	EndIf
EndFunction

Function ResetTemporaryStandoffState(Actor akPlayer, Bool abRestoreControls)
	IsWatchingFollower = False
	FollowerWatchStartTime = 0.0
	Bool WasKneeling = IsPlayerKneeling
	StopPlayerKneel(akPlayer)
	If abRestoreControls && !WasKneeling
		Game.EnablePlayerControls()
	EndIf
EndFunction

Function ProcessFollowerStandoffTick(Actor akPlayer)
	If !IsWatchingFollower
		Return
	EndIf

	Bool HostilesActive = HasHostileCombatNearPlayer(akPlayer)
	Bool TeammateFighting = HasFightingTeammateNearPlayer(akPlayer)
	Bool TimedOut = (Utility.GetCurrentRealTime() - FollowerWatchStartTime) >= FollowerWatchMaxSeconds

	If !HostilesActive || TimedOut
		If TimedOut
			Debug.Trace("[SimpleCaptivity] Follower standoff timed out; standing player up without captivity")
		Else
			Debug.Trace("[SimpleCaptivity] Hostile threats cleared; standing player up without captivity")
		EndIf
		ResetTemporaryStandoffState(akPlayer, True)
		akPlayer.StopCombat()
		akPlayer.StopCombatAlarm()
		EnsureConsequencesEnabled()
		Self.Stop()
		Return
	EndIf

	If !TeammateFighting
		Debug.Trace("[SimpleCaptivity] No active fighting teammate left while hostiles remain; starting captivity")
		ResetTemporaryStandoffState(akPlayer, True)
		StartCaptivity()
		Return
	EndIf

	If !IsPlayerKneeling
		StartPlayerKneel(akPlayer)
	EndIf

	RegisterForSingleUpdate(FollowerPollInterval)
EndFunction

; ---------------------------------------------------------------------------
; Captivity Start, Faction State & Update Loop
; ---------------------------------------------------------------------------

Float Function GetCaptivityDurationSeconds()
	Float Minutes = 5.0
	If SC_CaptivityMinutes != None
		Minutes = SC_CaptivityMinutes.GetValue()
		If Minutes <= 0.0
			Minutes = 5.0
		EndIf
	EndIf
	Return Minutes * 60.0
EndFunction

Function StartCaptivity()
	If SC_IsPlayerCaptive == None
		Debug.Trace("[SimpleCaptivity] StartCaptivity ABORTED: SC_IsPlayerCaptive is None")
		Return
	EndIf

	Debug.Trace("[SimpleCaptivity] StartCaptivity BEGIN")
	Actor PlayerRef = Game.GetPlayer()
	ResetTemporaryStandoffState(PlayerRef, True)

	If CaptureAnchor != None
		CaptureAnchor.Delete()
		CaptureAnchor = None
	EndIf

	CanEscape = False
	IsTethering = False
	IsEndingCaptivity = False
	HasExpiredTimer = False
	LastTetherRealTime = 0.0
	LastAttackEventTime = 0.0
	CaptivitySecondsRemaining = GetCaptivityDurationSeconds()
	CaptivityTimerInitialized = True
	LastCaptivityUpdateRealTime = Utility.GetCurrentRealTime()
	SC_IsPlayerCaptive.SetValueInt(1)

	Acheron.DisableProcessing(True)
	Acheron.DisableConsequence(True)

	If SC_CaptiveFaction != None
		PlayerRef.AddToFaction(SC_CaptiveFaction)
		PlayerRef.SetFactionRank(SC_CaptiveFaction, 0)
	EndIf

	Game.EnableFastTravel(False)
	SendModEvent(EVENT_ON_STATE_CHANGED, ARG_CAPTURED, VAL_CAPTURED)
	Debug.Trace("[SimpleCaptivity] Faction & ModEvent applied")

	If XMarker != None
		CaptureAnchor = PlayerRef.PlaceAtMe(XMarker)
	EndIf
	Debug.Trace("[SimpleCaptivity] CaptureAnchor placed: " + CaptureAnchor)

	Debug.Trace("[SimpleCaptivity] Confiscating gear to: " + SC_HiddenGearChestRef)
	Acheron.RemoveAllItems(PlayerRef, SC_HiddenGearChestRef, abExcludeWorn = False)

	If !Acheron.IsDefeated(PlayerRef)
		Debug.Trace("[SimpleCaptivity] Reapplying Acheron defeat state for the kneeling transition")
		Acheron.DefeatActor(PlayerRef)
	Else
		Debug.Trace("[SimpleCaptivity] Keeping Acheron defeat state for the kneeling transition")
	EndIf

	Utility.Wait(3.0)
	Acheron.RescueActor(PlayerRef, False)
	Acheron.PacifyActor(PlayerRef)
	ClearNearbyCombat(PlayerRef)
	Debug.Trace("[SimpleCaptivity] Player rescued & nearby combat cleared")

	RegisterForSingleUpdate(0.5)
	Debug.Trace("[SimpleCaptivity] Timer started for " + CaptivitySecondsRemaining + " seconds")

	If SC_Msg_CaptivityStart != None
		SC_Msg_CaptivityStart.Show()
	Else
		Debug.MessageBox("You have been taken captive. Your gear has been confiscated.")
	EndIf
EndFunction

Function ClearNearbyCombat(Actor akPlayer)
	If akPlayer == None
		Return
	EndIf

	Int Attempts = 0
	While Attempts < 60
		Actor NearbyActor = Game.FindRandomActorFromRef(akPlayer, CombatScanRadius)
		If NearbyActor != None && NearbyActor != akPlayer && !NearbyActor.IsDead() && !NearbyActor.IsPlayerTeammate()
			If NearbyActor.IsInCombat() || NearbyActor.IsHostileToActor(akPlayer)
				NearbyActor.StopCombat()
				NearbyActor.StopCombatAlarm()
				NearbyActor.EvaluatePackage()
			EndIf
		EndIf
		Attempts += 1
	EndWhile

	akPlayer.StopCombat()
	akPlayer.StopCombatAlarm()
EndFunction

Event OnUpdate()
	If SC_IsPlayerCaptive == None || IsEndingCaptivity
		Return
	EndIf

	Actor PlayerRef = Game.GetPlayer()

	If IsWatchingFollower
		ProcessFollowerStandoffTick(PlayerRef)
		Return
	EndIf

	If SC_IsPlayerCaptive.GetValueInt() == 0 || IsEndingCaptivity
		Return
	EndIf

	If !CanEscape

		Float NowTime = Utility.GetCurrentRealTime()
		If NowTime >= LastCaptivityUpdateRealTime
			CaptivitySecondsRemaining -= NowTime - LastCaptivityUpdateRealTime
		EndIf
		LastCaptivityUpdateRealTime = NowTime

		If !HasExpiredTimer && CaptivitySecondsRemaining <= 0.0
			If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0 || CanEscape || IsEndingCaptivity
				Return
			EndIf
			HasExpiredTimer = True
			CanEscape = True
			Game.EnableFastTravel(True)
			Debug.Trace("[SimpleCaptivity] OnUpdate: captivity timer expired, CanEscape = True")
			If SC_Msg_CaptivityExpired != None
				SC_Msg_CaptivityExpired.Show()
			Else
				Debug.MessageBox("Your captors are distracted. Make a run for it!")
			EndIf
			Return
		EndIf

		RegisterForSingleUpdate(0.5)
	EndIf
EndEvent

; ---------------------------------------------------------------------------
; Location Tethering & Session Teardown
; ---------------------------------------------------------------------------

Function HandleLocationChange(Location akOldLoc, Location akNewLoc)
	Debug.Trace("[SimpleCaptivity] HandleLocationChange: old=" + akOldLoc + " new=" + akNewLoc + " CanEscape=" + CanEscape + " IsEnding=" + IsEndingCaptivity)

	Actor PlayerRef = Game.GetPlayer()
	If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0 || IsEndingCaptivity
		Debug.Trace("[SimpleCaptivity] Ignoring location change; player is not captive or session is ending")
		Return
	EndIf

	If CanEscape
		Debug.Trace("[SimpleCaptivity] CanEscape is True; calling FinishCaptivity")
		FinishCaptivity()
		Return
	EndIf

	Float NowTime = Utility.GetCurrentRealTime()
	If IsTethering || (LastTetherRealTime > 0.0 && (NowTime - LastTetherRealTime) < TetherCooldownSeconds)
		Debug.Trace("[SimpleCaptivity] Skipping duplicate/cooldown tether location change")
		Return
	EndIf

	IsTethering = True
	LastTetherRealTime = NowTime

	Utility.Wait(0.5)
	If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0 || CanEscape || IsEndingCaptivity
		IsTethering = False
		Return
	EndIf

	Float Chance = 0.0
	If SC_EscapeAttemptChance != None
		Chance = SC_EscapeAttemptChance.GetValue()
	EndIf
	If Chance < 0.0
		Chance = 0.0
	ElseIf Chance > 40.0
		Chance = 40.0
	EndIf

	If Chance > 0.0
		Float Roll = Utility.RandomFloat(0.0, 100.0)
		Debug.Trace("[SimpleCaptivity] Early escape roll=" + Roll + " vs chance=" + Chance)
		If Roll <= Chance
			Debug.Trace("[SimpleCaptivity] Early escape succeeded; calling FinishCaptivity")
			IsTethering = False
			FinishCaptivity()
			Return
		EndIf
	EndIf

	If CaptureAnchor != None
		Debug.Trace("[SimpleCaptivity] Early escape failed or disabled; teleporting player back to CaptureAnchor")
		PlayerRef.MoveTo(CaptureAnchor)
		If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0 || CanEscape || IsEndingCaptivity
			IsTethering = False
			Return
		EndIf

		If SC_CaptiveFaction != None
			PlayerRef.AddToFaction(SC_CaptiveFaction)
			PlayerRef.SetFactionRank(SC_CaptiveFaction, 0)
		EndIf
		Acheron.PacifyActor(PlayerRef)
		PlayerRef.StopCombat()
		PlayerRef.StopCombatAlarm()
		SetNearbyCaptorCombat(PlayerRef, False)
		LastAttackEventTime = 0.0

		If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0 || CanEscape || IsEndingCaptivity
			IsTethering = False
			Return
		EndIf
		SendModEvent(EVENT_ON_STATE_CHANGED, ARG_ESCAPE_FAILED, VAL_ESCAPE_FAILED)
		Debug.Trace("[SimpleCaptivity] ModEvent raised: " + EVENT_ON_STATE_CHANGED + " (" + ARG_ESCAPE_FAILED + ", " + VAL_ESCAPE_FAILED + ")")
		If SC_IsPlayerCaptive.GetValueInt() != 0 && !CanEscape && !IsEndingCaptivity
			If SC_Msg_TetherDragBack != None
				SC_Msg_TetherDragBack.Show()
			Else
				Debug.MessageBox("Your captors drag you back...")
			EndIf
		EndIf
	Else
		Debug.Trace("[SimpleCaptivity] WARNING: CaptureAnchor is None!")
	EndIf

	IsTethering = False
EndFunction

; ---------------------------------------------------------------------------
; Captive Action Mod Events
; ---------------------------------------------------------------------------

Bool Function CanRaiseCaptiveActionEvent()
	If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0 || IsEndingCaptivity
		Return False
	EndIf

	Return Game.GetPlayer() != None
EndFunction

Function RaiseCaptiveActionEvent(String asEventName, Float afValue)
	If !CanRaiseCaptiveActionEvent()
		Return
	EndIf

	SendModEvent(asEventName, "", afValue)
	Debug.Trace("[SimpleCaptivity] ModEvent raised: " + asEventName + " (" + afValue + ")")
EndFunction

; Fires when the captive opens a chest
Function HandleChestOpened()
	RaiseCaptiveActionEvent(EVENT_ON_CHEST_OPENED, VAL_ON_CHEST_OPEN)
EndFunction

; Fires when the captive fails a pickpocket attempt
Function HandleFailedPickpocket()
	RaiseCaptiveActionEvent(EVENT_ON_FAILED_PICKPOCKET, VAL_FAILED_PICKPOCKET)
EndFunction

Function HandleCaptorAttacked(Actor akCaptor)
	If IsTethering || !CanRaiseCaptiveActionEvent() || akCaptor == None || akCaptor == Game.GetPlayer() || akCaptor.IsPlayerTeammate() || !IsActorInCaptorFaction(akCaptor)
		Return
	EndIf

	Actor PlayerRef = Game.GetPlayer()
	If SC_CaptiveFaction != None && PlayerRef.IsInFaction(SC_CaptiveFaction)
		PlayerRef.SetFactionRank(SC_CaptiveFaction, -1)
		PlayerRef.RemoveFromFaction(SC_CaptiveFaction)
	EndIf

	If Acheron.IsPacified(PlayerRef)
		Acheron.ReleaseActor(PlayerRef)
	EndIf

	If !akCaptor.IsDead()
		akCaptor.StartCombat(PlayerRef)
	EndIf

	Float NowTime = Utility.GetCurrentRealTime()
	If LastAttackEventTime > 0.0 && NowTime >= LastAttackEventTime && (NowTime - LastAttackEventTime) < AttackEventCooldownSeconds
		Return
	EndIf
	LastAttackEventTime = NowTime

	PlayerRef.EvaluatePackage()
	SetNearbyCaptorCombat(PlayerRef, True)
	RaiseCaptiveActionEvent(EVENT_ON_CAPTOR_ATTACKED, VAL_ON_CAPTOR_ATTACK)
EndFunction

Function SetNearbyCaptorCombat(Actor akPlayer, Bool abStartCombat)
	If akPlayer == None
		Return
	EndIf

	Actor[] NearbyActors = PO3_SKSEFunctions.GetActorsByProcessingLevel(0)
	WorldSpace PlayerWorld = akPlayer.GetWorldSpace()
	Cell PlayerCell = akPlayer.GetParentCell()
	Int i = 0
	While i < NearbyActors.Length && CanRaiseCaptiveActionEvent() && (!abStartCombat || !IsTethering)
		Actor Nearby = NearbyActors[i]
		If Nearby != None && Nearby != akPlayer && !Nearby.IsDead() && !Nearby.IsPlayerTeammate()
			If (PlayerWorld != None && Nearby.GetWorldSpace() == PlayerWorld) || (PlayerWorld == None && Nearby.GetParentCell() == PlayerCell)
				If Nearby.GetDistance(akPlayer) <= CombatScanRadius && IsActorInCaptorFaction(Nearby)
					If abStartCombat
						Nearby.StartCombat(akPlayer)
					Else
						Nearby.StopCombat()
						Nearby.StopCombatAlarm()
						Nearby.EvaluatePackage()
					EndIf
				EndIf
			EndIf
		EndIf
		i += 1
	EndWhile
EndFunction

Function FinishCaptivity()
	If IsEndingCaptivity
		Debug.Trace("[SimpleCaptivity] FinishCaptivity skipped; already ending")
		Return
	EndIf

	IsEndingCaptivity = True
	Debug.Trace("[SimpleCaptivity] FinishCaptivity BEGIN")

	Actor PlayerRef = Game.GetPlayer()
	EndCaptivitySession(PlayerRef, ARG_ESCAPED, True)

	If SC_Msg_CaptivityEnd != None
		SC_Msg_CaptivityEnd.Show()
	Else
		Debug.MessageBox("You have escaped captivity and recovered your gear.")
	EndIf

	Debug.Trace("[SimpleCaptivity] Stopping quest")
	Self.Stop()
EndFunction

Function EndCaptivitySession(Actor akPlayer, String asStateName, Bool abReturnGear)
	UnregisterForUpdate()
	ResetTemporaryStandoffState(akPlayer, True)

	CanEscape = False
	IsTethering = False
	HasExpiredTimer = False
	CaptivityTimerInitialized = False
	CaptivitySecondsRemaining = 0.0
	LastCaptivityUpdateRealTime = 0.0
	LastTetherRealTime = 0.0
	LastAttackEventTime = 0.0

	If SC_IsPlayerCaptive != None
		SC_IsPlayerCaptive.SetValueInt(0)
	EndIf

	If abReturnGear && SC_HiddenGearChestRef != None
		Debug.Trace("[SimpleCaptivity] Returning gear from: " + SC_HiddenGearChestRef)
		SC_HiddenGearChestRef.RemoveAllItems(akPlayer, abKeepOwnership = True)
	ElseIf abReturnGear && SC_HiddenGearChestRef == None
		Debug.Trace("[SimpleCaptivity] WARNING: SC_HiddenGearChestRef is None!")
	EndIf

	If akPlayer != None
		If SC_CaptiveFaction != None
			akPlayer.SetFactionRank(SC_CaptiveFaction, -1)
			akPlayer.RemoveFromFaction(SC_CaptiveFaction)
		EndIf
		akPlayer.StopCombat()
		akPlayer.StopCombatAlarm()
		Acheron.ReleaseActor(akPlayer)
		akPlayer.EvaluatePackage()
	EndIf

	Acheron.DisableConsequence(False)
	Acheron.DisableProcessing(False)
	Game.EnableFastTravel(True)

	If asStateName == ARG_ESCAPED
		SendModEvent(EVENT_ON_STATE_CHANGED, asStateName, VAL_ESCAPED)
		Debug.Trace("[SimpleCaptivity] State ended (" + asStateName + ") & ModEvent sent")
	Else
		Debug.Trace("[SimpleCaptivity] State ended (" + asStateName + ") without ModEvent")
	EndIf

	If CaptureAnchor != None
		CaptureAnchor.Delete()
		CaptureAnchor = None
	EndIf

	IsEndingCaptivity = False
EndFunction