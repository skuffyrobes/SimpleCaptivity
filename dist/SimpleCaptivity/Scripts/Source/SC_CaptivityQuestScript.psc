Scriptname SC_CaptivityQuestScript extends Quest

Faction Property SC_CaptiveFaction Auto
GlobalVariable Property SC_IsPlayerCaptive Auto
GlobalVariable Property SC_CaptivityMinutes Auto
ObjectReference Property SC_HiddenGearChestRef Auto
Static Property XMarker Auto

Bool CanEscape = False
ObjectReference CaptureAnchor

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
    Acheron.DisableProcessing(True)
    Acheron.DisableConsequence(True)
    PlayerRef.AddToFaction(SC_CaptiveFaction)
    PlayerRef.SetFactionRank(SC_CaptiveFaction, 0)
    Game.EnableFastTravel(False)
    SendModEvent("SimpleCaptivity_OnStateChanged", "Captured", 1.0)
    Debug.Trace("[SimpleCaptivity] Faction & ModEvent applied")

    ; 2. Recover from bleedout while keeping Acheron pacification active, and drop combat
    Acheron.RescueActor(PlayerRef, False)
    Acheron.PacifyActor(PlayerRef)
    PacifyNearbyEnemies(PlayerRef)
    Debug.Trace("[SimpleCaptivity] Player rescued & nearby enemies pacified")

    ; 3. Drop an invisible anchor marker at capture spot for cell-change tethering
    CaptureAnchor = PlayerRef.PlaceAtMe(XMarker)
    Debug.Trace("[SimpleCaptivity] CaptureAnchor placed: " + CaptureAnchor)

    ; 4. Move all non-quest items (including worn gear) into the hidden chest
    Debug.Trace("[SimpleCaptivity] Confiscating gear to: " + SC_HiddenGearChestRef)
    Acheron.RemoveAllItems(PlayerRef, SC_HiddenGearChestRef, abExcludeWorn = False)

    ; 5. Start real-time captivity timer & show center-screen capture popup
    Float Minutes = SC_CaptivityMinutes.GetValue()
    If Minutes <= 0.0
        Minutes = 5.0
    EndIf
    RegisterForSingleUpdate(Minutes * 60.0)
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
    Debug.Trace("[SimpleCaptivity] OnUpdate fired: timer expired, CanEscape = True")
    CanEscape = True
    Game.EnableFastTravel(True)
    Debug.MessageBox("Your captors are distracted. Make a run for it!")
EndEvent

Function HandleLocationChange(Location akOldLoc, Location akNewLoc)
    Debug.Trace("[SimpleCaptivity] HandleLocationChange: old=" + akOldLoc + " new=" + akNewLoc + " CanEscape=" + CanEscape)
    Actor PlayerRef = Game.GetPlayer()

    ; Guard against firing if player is not actively captive
    If SC_IsPlayerCaptive.GetValueInt() == 0
        Debug.Trace("[SimpleCaptivity] Ignoring location change; player is not captive")
        Return
    EndIf

    If !CanEscape
        ; Pause briefly so Skyrim finishes any active cell transition before MoveTo
        Utility.Wait(0.5)
        If CaptureAnchor != None
            Debug.Trace("[SimpleCaptivity] Teleporting player back to CaptureAnchor")
            PlayerRef.MoveTo(CaptureAnchor)
        Else
            Debug.Trace("[SimpleCaptivity] WARNING: CaptureAnchor is None!")
        EndIf
        Debug.Notification("Your captors drag you back...")
    Else
        Debug.Trace("[SimpleCaptivity] CanEscape is True; calling FinishCaptivity")
        FinishCaptivity()
    EndIf
EndFunction

Function FinishCaptivity()
    Debug.Trace("[SimpleCaptivity] FinishCaptivity BEGIN")
    Actor PlayerRef = Game.GetPlayer()

    ; 1. Dump all confiscated gear back into the player's inventory
    If SC_HiddenGearChestRef != None
        Debug.Trace("[SimpleCaptivity] Returning gear from: " + SC_HiddenGearChestRef)
        SC_HiddenGearChestRef.RemoveAllItems(PlayerRef, abKeepOwnership = True)
    Else
        Debug.Trace("[SimpleCaptivity] WARNING: SC_HiddenGearChestRef is None!")
    EndIf

    ; 2. Remove captive faction, release Acheron pacification/processing, and broadcast escape
    PlayerRef.RemoveFromFaction(SC_CaptiveFaction)
    SC_IsPlayerCaptive.SetValueInt(0)
    Acheron.ReleaseActor(PlayerRef)
    Acheron.DisableConsequence(False)
    Acheron.DisableProcessing(False)
    Game.EnableFastTravel(True)
    SendModEvent("SimpleCaptivity_OnStateChanged", "Escaped", 0.0)
    Debug.Trace("[SimpleCaptivity] Player released & ModEvent sent")

    ; 3. Clean up anchor marker and stop quest
    If CaptureAnchor != None
        CaptureAnchor.Delete()
        CaptureAnchor = None
    EndIf

    Debug.MessageBox("You have escaped captivity and recovered your gear.")
    Debug.Trace("[SimpleCaptivity] Stopping quest")
    Self.Stop()
EndFunction