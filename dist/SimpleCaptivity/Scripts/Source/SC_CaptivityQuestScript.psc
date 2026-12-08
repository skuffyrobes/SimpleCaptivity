Scriptname SC_CaptivityQuestScript extends Quest

Faction Property SC_CaptiveFaction Auto
GlobalVariable Property SC_IsPlayerCaptive Auto
GlobalVariable Property SC_CaptivityMinutes Auto
GlobalVariable Property SC_EscapeAttemptChance Auto
ObjectReference Property SC_HiddenGearChestRef Auto
Static Property XMarker Auto

Bool Property SC_ReturnGearOnHostileBreak = False Auto
Float Property FollowerWatchMaxSeconds = 30.0 Auto
Float Property FollowerPollInterval = 0.5 Auto
Float Property CombatScanRadius = 3500.0 Auto
Float Property TetherCooldownSeconds = 2.0 Auto

Message Property SC_Msg_CaptivityStart Auto
Message Property SC_Msg_CaptivityExpired Auto
Message Property SC_Msg_TetherDragBack Auto
Message Property SC_Msg_CaptivityEnd Auto

String Property EVENT_ON_STATE_CHANGED = "SimpleCaptivity_OnStateChanged" AutoReadOnly
String Property ARG_CAPTURED = "Captured" AutoReadOnly
String Property ARG_ESCAPE_FAILED = "EscapeFailed" AutoReadOnly
String Property ARG_ESCAPED = "Escaped" AutoReadOnly
String Property ARG_FOUGHT_BACK = "FoughtBack" AutoReadOnly

Float Property VAL_CAPTURED = 1.0 AutoReadOnly
Float Property VAL_ESCAPED = 0.0 AutoReadOnly
Float Property VAL_ESCAPE_FAILED = 2.0 AutoReadOnly

Bool CanEscape = False
Bool IsTethering = False
Bool HasExpiredTimer = False
Bool IsWatchingFollower = False
Bool IsPlayerKneeling = False
Bool IsEndingCaptivity = False

Float CaptivityEndRealTime = 0.0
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
			RegisterForSingleUpdate(0.5)
		EndIf
	ElseIf IsWatchingFollower
		RegisterForSingleUpdate(FollowerPollInterval)
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; Quest Stage & Combat Proximity Checks
; ---------------------------------------------------------------------------

Event OnStageSet(int auiStageID, int auiItemID)
	Debug.Trace("[SimpleCaptivity] OnStageSet fired: stage=" + auiStageID)
	If auiStageID != 0
		Return
	EndIf

	If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() != 0 || IsEndingCaptivity
		Return
	EndIf

	If IsWatchingFollower
		Debug.Trace("[SimpleCaptivity] OnStageSet ignored; already watching follower standoff")
		Return
	EndIf

	Actor PlayerRef = Game.GetPlayer()
	If HasFightingTeammateNearPlayer(PlayerRef) && HasHostileCombatNearPlayer(PlayerRef)
		BeginFollowerStandoff(PlayerRef)
	Else
		StartCaptivity()
	EndIf
EndEvent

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
	If akPlayer == None || IsPlayerKneeling
		Return
	EndIf

	IsPlayerKneeling = True
	Game.DisablePlayerControls(True, True, False, True, False, True, True, False, 0)
	akPlayer.SetGhost(True)
	Debug.SendAnimationEvent(akPlayer, "BleedoutStart")
EndFunction

Function StopPlayerKneel(Actor akPlayer)
	If akPlayer == None
		IsPlayerKneeling = False
		Return
	EndIf

	If IsPlayerKneeling
		Debug.SendAnimationEvent(akPlayer, "BleedoutStop")
		akPlayer.SetGhost(False)
		Game.EnablePlayerControls()
		IsPlayerKneeling = False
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

	SC_IsPlayerCaptive.SetValueInt(1)
	CanEscape = False
	IsTethering = False
	IsEndingCaptivity = False
	HasExpiredTimer = False
	LastTetherRealTime = 0.0

	Acheron.DisableProcessing(True)
	Acheron.DisableConsequence(True)

	If SC_CaptiveFaction != None
		PlayerRef.AddToFaction(SC_CaptiveFaction)
		PlayerRef.SetFactionRank(SC_CaptiveFaction, 0)
	EndIf

	Game.EnableFastTravel(False)
	SendModEvent(EVENT_ON_STATE_CHANGED, ARG_CAPTURED, VAL_CAPTURED)
	Debug.Trace("[SimpleCaptivity] Faction & ModEvent applied")

	StartPlayerKneel(PlayerRef)
	Utility.Wait(3.0)
	StopPlayerKneel(PlayerRef)

	If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() != 1 || CanEscape || IsEndingCaptivity
		Debug.Trace("[SimpleCaptivity] StartCaptivity aborted after kneel wait; captivity state changed")
		Game.EnablePlayerControls()
		Return
	EndIf

	Acheron.RescueActor(PlayerRef, False)
	Acheron.PacifyActor(PlayerRef)
	ClearNearbyCombat(PlayerRef)
	Debug.Trace("[SimpleCaptivity] Player rescued & nearby combat cleared")

	If XMarker != None
		CaptureAnchor = PlayerRef.PlaceAtMe(XMarker)
	EndIf
	Debug.Trace("[SimpleCaptivity] CaptureAnchor placed: " + CaptureAnchor)

	Debug.Trace("[SimpleCaptivity] Confiscating gear to: " + SC_HiddenGearChestRef)
	Acheron.RemoveAllItems(PlayerRef, SC_HiddenGearChestRef, abExcludeWorn = False)

	Float Minutes = 5.0
	If SC_CaptivityMinutes != None
		Minutes = SC_CaptivityMinutes.GetValue()
		If Minutes <= 0.0
			Minutes = 5.0
		EndIf
	EndIf

	CaptivityEndRealTime = Utility.GetCurrentRealTime() + (Minutes * 60.0)
	RegisterForSingleUpdate(0.5)
	Debug.Trace("[SimpleCaptivity] Timer started for " + Minutes + " minutes")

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
		If DetectCaptiveAttack(PlayerRef)
			Return
		EndIf

		If !HasExpiredTimer && Utility.GetCurrentRealTime() >= CaptivityEndRealTime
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

Bool Function DetectCaptiveAttack(Actor akPlayer)
	If akPlayer == None || akPlayer.IsOnMount() || Utility.IsInMenuMode()
		Return False
	EndIf

	; WeaponState: 0 = sheathed, 1 = wanting to draw, 2 = drawn, 3 = wanting to sheathe, 4 = sheathed
	Int WeaponState = akPlayer.GetAnimationVariableInt("WeaponState")
	Bool IsBashing = akPlayer.GetAnimationVariableBool("IsBashing")
	Bool RawAttacking = akPlayer.GetAnimationVariableBool("IsAttacking")
	Bool IsWeaponAttack = RawAttacking && (IsBashing || WeaponState == 2)
	Bool IsSpellCasting = akPlayer.GetAnimationVariableBool("IsCastingDual") || akPlayer.GetAnimationVariableBool("IsCastingRight") || akPlayer.GetAnimationVariableBool("IsCastingLeft")

	If !IsWeaponAttack && !IsSpellCasting
		Return False
	EndIf

	Actor ClosestTarget = None
	Float ClosestDist = 500.0
	Int Attempts = 0
	While Attempts < 30
		Actor Candidate = Game.FindRandomActorFromRef(akPlayer, 500.0)
		If Candidate != None && Candidate != akPlayer && !Candidate.IsDead() && !Candidate.IsPlayerTeammate()
			If Candidate.IsHostileToActor(akPlayer)
				Float Dist = akPlayer.GetDistance(Candidate)
				If Dist < ClosestDist
					ClosestDist = Dist
					ClosestTarget = Candidate
				EndIf
			EndIf
		EndIf
		Attempts += 1
	EndWhile

	If ClosestTarget != None
		Debug.Trace("[SimpleCaptivity] DetectCaptiveAttack triggered against hostile actor: " + ClosestTarget + " | RawAttacking=" + RawAttacking + " WeaponState=" + WeaponState + " IsBashing=" + IsBashing + " IsSpellCasting=" + IsSpellCasting)
		BreakCaptivityOnAttack(ClosestTarget)
		Return True
	EndIf

	Return False
EndFunction

; ---------------------------------------------------------------------------
; Location Tethering, Hostile Break & Session Teardown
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

Function BreakCaptivityOnAttack(Actor akAggressor = None)
	If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0 || IsEndingCaptivity
		Debug.Trace("[SimpleCaptivity] BreakCaptivityOnAttack skipped; player is not captive or already ending")
		Return
	EndIf

	IsEndingCaptivity = True
	Debug.Trace("[SimpleCaptivity] BreakCaptivityOnAttack BEGIN; aggressor=" + akAggressor)

	Actor PlayerRef = Game.GetPlayer()
	EndCaptivitySession(PlayerRef, ARG_FOUGHT_BACK, SC_ReturnGearOnHostileBreak)
	RestoreHostilityToNearbyActors(PlayerRef, akAggressor, True)

	Debug.Trace("[SimpleCaptivity] Stopping quest after BreakCaptivityOnAttack")
	Self.Stop()
EndFunction

Function RestoreHostilityToNearbyActors(Actor akPlayer, Actor akSpecificTarget = None, Bool abStartCombat = False)
	If akSpecificTarget != None && akSpecificTarget != akPlayer && !akSpecificTarget.IsDead()
		Acheron.ReleaseActor(akSpecificTarget)
		akSpecificTarget.StopCombat()
		akSpecificTarget.StopCombatAlarm()
		akSpecificTarget.EvaluatePackage()
		If abStartCombat && !akSpecificTarget.IsPlayerTeammate()
			akSpecificTarget.StartCombat(akPlayer)
		EndIf
	EndIf

	If akPlayer == None
		Return
	EndIf

	Int Attempts = 0
	While Attempts < 60
		Actor NearbyActor = Game.FindRandomActorFromRef(akPlayer, CombatScanRadius)
		If NearbyActor != None && NearbyActor != akPlayer && !NearbyActor.IsDead() && !NearbyActor.IsPlayerTeammate()
			Bool InCaptorFaction = (SC_CaptiveFaction != None && NearbyActor.IsInFaction(SC_CaptiveFaction))
			Bool ShouldRestore = (NearbyActor == akSpecificTarget) || InCaptorFaction || NearbyActor.IsHostileToActor(akPlayer) || NearbyActor.IsInCombat()
			If ShouldRestore
				Acheron.ReleaseActor(NearbyActor)
				NearbyActor.StopCombat()
				NearbyActor.StopCombatAlarm()
				NearbyActor.EvaluatePackage()
				If abStartCombat
					NearbyActor.StartCombat(akPlayer)
				EndIf
			EndIf
		EndIf
		Attempts += 1
	EndWhile

	akPlayer.EvaluatePackage()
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
	CaptivityEndRealTime = 0.0
	LastTetherRealTime = 0.0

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