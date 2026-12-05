Scriptname SC_CaptivityQuestScript extends Quest

Faction Property SC_CaptiveFaction Auto
GlobalVariable Property SC_IsPlayerCaptive Auto
GlobalVariable Property SC_CaptivityMinutes Auto
ObjectReference Property SC_HiddenGearChestRef Auto
Static Property XMarker Auto
Bool Property SC_ReturnGearOnHostileBreak = False Auto

Bool CanEscape = False
Bool IsTethering = False
Bool HasExpiredTimer = False
Float CaptivityEndRealTime = 0.0
ObjectReference CaptureAnchor

Event OnInit()
    Debug.Trace("[SimpleCaptivity] OnInit fired")
    EnsureConsequencesEnabled()
    ReconcileCaptiveState("OnInit")
EndEvent

Function OnSaveLoaded()
    Debug.Trace("[SimpleCaptivity] OnSaveLoaded fired")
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

    If CaptiveState != 0
        Game.EnableFastTravel(CanEscape)
        If !CanEscape && !HasExpiredTimer
            RegisterForSingleUpdate(0.5)
        EndIf
    EndIf
EndFunction

Event OnStageSet(int auiStageID, int auiItemID)
    Debug.Trace("[SimpleCaptivity] OnStageSet fired: stage=" + auiStageID)
    ; Only trigger when Acheron explicitly activates Stage 0 on defeat
    If auiStageID == 0 && SC_IsPlayerCaptive.GetValueInt() == 0
        StartCaptivity()
    EndIf
EndEvent

Function StartCaptivity()
    Debug.Trace("[SimpleCaptivity] StartCaptivity BEGIN")
    Actor PlayerRef = Game.GetPlayer()

    ; 1. Mark captive state, pause Acheron defeat processing, & broadcast ModEvent
    SC_IsPlayerCaptive.SetValueInt(1)
    CanEscape = False
    IsTethering = False
    HasExpiredTimer = False
    Acheron.DisableProcessing(True)
    Acheron.DisableConsequence(True)
    If SC_CaptiveFaction != None
        PlayerRef.AddToFaction(SC_CaptiveFaction)
        PlayerRef.SetFactionRank(SC_CaptiveFaction, 0)
    EndIf
    Game.EnableFastTravel(False)
    SendModEvent("SimpleCaptivity_OnStateChanged", "Captured", 1.0)
    Debug.Trace("[SimpleCaptivity] Faction & ModEvent applied")

    ; 2. Recover from bleedout while keeping Acheron pacification active, and drop combat
    Acheron.RescueActor(PlayerRef, False)
    Acheron.PacifyActor(PlayerRef)
    PacifyNearbyEnemies(PlayerRef)
    Debug.Trace("[SimpleCaptivity] Player rescued & nearby enemies pacified")

    ; 3. Drop an invisible anchor marker at capture spot for cell-change tethering
    If XMarker != None
        CaptureAnchor = PlayerRef.PlaceAtMe(XMarker)
    EndIf
    Debug.Trace("[SimpleCaptivity] CaptureAnchor placed: " + CaptureAnchor)

    ; 4. Move all non-quest items (including worn gear) into the hidden chest
    Debug.Trace("[SimpleCaptivity] Confiscating gear to: " + SC_HiddenGearChestRef)
    Acheron.RemoveAllItems(PlayerRef, SC_HiddenGearChestRef, abExcludeWorn = False)

    ; 5. Start real-time captivity deadline & fast attack/escape monitor poll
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
    Debug.MessageBox("You have been taken captive. Your gear has been confiscated.")
EndFunction

Function PacifyNearbyEnemies(Actor akPlayer)
    ; Increase attempts for high-density spawn mods like Populated Skyrim
    Int Attempts = 0
    While Attempts < 60
        Actor NearbyActor = Game.FindRandomActorFromRef(akPlayer, 3500.0)
        If NearbyActor != None && NearbyActor != akPlayer && !NearbyActor.IsDead()
            If NearbyActor.IsInCombat() || NearbyActor.IsHostileToActor(akPlayer)
                Acheron.PacifyActor(NearbyActor)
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
    If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0
        Return
    EndIf

    Actor PlayerRef = Game.GetPlayer()

    If !CanEscape
        If DetectCaptiveAttack(PlayerRef)
            Return
        EndIf

        If !HasExpiredTimer && Utility.GetCurrentRealTime() >= CaptivityEndRealTime
            HasExpiredTimer = True
            CanEscape = True
            Game.EnableFastTravel(True)
            Debug.Trace("[SimpleCaptivity] OnUpdate: captivity timer expired, CanEscape = True")
            Debug.MessageBox("Your captors are distracted. Make a run for it!")
            Return
        EndIf

        RegisterForSingleUpdate(0.5)
    EndIf
EndEvent

Bool Function DetectCaptiveAttack(Actor akPlayer)
    If akPlayer == None
        Return False
    EndIf

    Bool IsAttacking = akPlayer.GetAnimationVariableBool("IsAttacking")
    Bool IsCasting = akPlayer.GetAnimationVariableBool("IsCastingDual") || akPlayer.GetAnimationVariableBool("bIsCasting")
    If !IsAttacking && !IsCasting
        Return False
    EndIf

    Actor ClosestTarget = None
    Float ClosestDist = 500.0
    Int Attempts = 0
    While Attempts < 25
        Actor Candidate = Game.FindRandomActorFromRef(akPlayer, 500.0)
        If Candidate != None && Candidate != akPlayer && !Candidate.IsDead() && !Candidate.IsPlayerTeammate()
            Float Dist = akPlayer.GetDistance(Candidate)
            If Dist < ClosestDist
                ClosestDist = Dist
                ClosestTarget = Candidate
            EndIf
        EndIf
        Attempts += 1
    EndWhile

    If ClosestTarget != None
        Debug.Trace("[SimpleCaptivity] DetectCaptiveAttack triggered against: " + ClosestTarget)
        BreakCaptivityOnAttack(ClosestTarget)
        Return True
    EndIf

    Return False
EndFunction

Function HandleLocationChange(Location akOldLoc, Location akNewLoc)
    Debug.Trace("[SimpleCaptivity] HandleLocationChange: old=" + akOldLoc + " new=" + akNewLoc + " CanEscape=" + CanEscape)
    Actor PlayerRef = Game.GetPlayer()

    ; Guard against firing if player is not actively captive
    If SC_IsPlayerCaptive.GetValueInt() == 0
        Debug.Trace("[SimpleCaptivity] Ignoring location change; player is not captive")
        Return
    EndIf

    If !CanEscape
        If IsTethering
            Debug.Trace("[SimpleCaptivity] Already tethering player; skipping duplicate location change")
            Return
        EndIf

        IsTethering = True
        ; Pause briefly so Skyrim finishes any active cell transition before MoveTo
        Utility.Wait(0.5)
        If CaptureAnchor != None && SC_IsPlayerCaptive.GetValueInt() != 0 && !CanEscape
            Debug.Trace("[SimpleCaptivity] Teleporting player back to CaptureAnchor")
            PlayerRef.MoveTo(CaptureAnchor)
        ElseIf CaptureAnchor == None
            Debug.Trace("[SimpleCaptivity] WARNING: CaptureAnchor is None!")
        EndIf
        Debug.MessageBox("Your captors drag you back...")
        IsTethering = False
    Else
        Debug.Trace("[SimpleCaptivity] CanEscape is True; calling FinishCaptivity")
        FinishCaptivity()
    EndIf
EndFunction

Function BreakCaptivityOnAttack(Actor akAggressor = None)
    If SC_IsPlayerCaptive == None || SC_IsPlayerCaptive.GetValueInt() == 0
        Debug.Trace("[SimpleCaptivity] BreakCaptivityOnAttack skipped; player is not captive")
        Return
    EndIf

    Debug.Trace("[SimpleCaptivity] BreakCaptivityOnAttack BEGIN; aggressor=" + akAggressor)
    Actor PlayerRef = Game.GetPlayer()

    EndCaptivitySession(PlayerRef, "Attacked", 0.0, SC_ReturnGearOnHostileBreak, False, "You fought back—your captors turn on you!")
    RestoreHostilityToNearbyActors(PlayerRef, akAggressor)

    Debug.Trace("[SimpleCaptivity] Stopping quest after BreakCaptivityOnAttack")
    Self.Stop()
EndFunction

Function RestoreHostilityToNearbyActors(Actor akPlayer, Actor akSpecificTarget = None)
    If akSpecificTarget != None && akSpecificTarget != akPlayer && !akSpecificTarget.IsDead()
        Acheron.ReleaseActor(akSpecificTarget)
        akSpecificTarget.StopCombat()
        akSpecificTarget.StopCombatAlarm()
        akSpecificTarget.EvaluatePackage()
        If !akSpecificTarget.IsPlayerTeammate()
            akSpecificTarget.StartCombat(akPlayer)
        EndIf
    EndIf

    Int Attempts = 0
    While Attempts < 60
        Actor NearbyActor = Game.FindRandomActorFromRef(akPlayer, 3500.0)
        If NearbyActor != None && NearbyActor != akPlayer && !NearbyActor.IsDead()
            Acheron.ReleaseActor(NearbyActor)
            NearbyActor.StopCombat()
            NearbyActor.StopCombatAlarm()
            NearbyActor.EvaluatePackage()
            If !NearbyActor.IsPlayerTeammate() && (NearbyActor == akSpecificTarget || NearbyActor.IsInFaction(SC_CaptiveFaction) == False || NearbyActor.IsHostileToActor(akPlayer))
                NearbyActor.StartCombat(akPlayer)
            EndIf
        EndIf
        Attempts += 1
    EndWhile

    akPlayer.EvaluatePackage()
EndFunction

Function FinishCaptivity()
    Debug.Trace("[SimpleCaptivity] FinishCaptivity BEGIN")
    Actor PlayerRef = Game.GetPlayer()

    EndCaptivitySession(PlayerRef, "Escaped", 0.0, True, True, "You have escaped captivity and recovered your gear.")

    Debug.Trace("[SimpleCaptivity] Stopping quest")
    Self.Stop()
EndFunction

Function EndCaptivitySession(Actor akPlayer, String asStateName, Float afModEventArg, Bool abReturnGear, Bool abUseMessageBox, String asMessage)
    UnregisterForUpdate()
    CanEscape = False
    IsTethering = False
    HasExpiredTimer = False
    CaptivityEndRealTime = 0.0

    If abReturnGear && SC_HiddenGearChestRef != None
        Debug.Trace("[SimpleCaptivity] Returning gear from: " + SC_HiddenGearChestRef)
        SC_HiddenGearChestRef.RemoveAllItems(akPlayer, abKeepOwnership = True)
    ElseIf abReturnGear && SC_HiddenGearChestRef == None
        Debug.Trace("[SimpleCaptivity] WARNING: SC_HiddenGearChestRef is None!")
    EndIf

    If SC_CaptiveFaction != None
        akPlayer.RemoveFromFaction(SC_CaptiveFaction)
    EndIf
    SC_IsPlayerCaptive.SetValueInt(0)

    Acheron.ReleaseActor(akPlayer)
    Acheron.DisableConsequence(False)
    Acheron.DisableProcessing(False)
    Game.EnableFastTravel(True)

    SendModEvent("SimpleCaptivity_OnStateChanged", asStateName, afModEventArg)
    Debug.Trace("[SimpleCaptivity] State ended (" + asStateName + ") & ModEvent sent")

    If CaptureAnchor != None
        CaptureAnchor.Delete()
        CaptureAnchor = None
    EndIf

    If asMessage != ""
        If abUseMessageBox
            Debug.MessageBox(asMessage)
        Else
            Debug.Notification(asMessage)
        EndIf
    EndIf
EndFunction