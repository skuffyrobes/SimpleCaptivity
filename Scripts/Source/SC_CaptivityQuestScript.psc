Scriptname SC_CaptivityQuestScript extends Quest

Faction Property SC_CaptiveFaction Auto
GlobalVariable Property SC_IsPlayerCaptive Auto
GlobalVariable Property SC_CaptivityMinutes Auto
ObjectReference Property SC_HiddenGearChestRef Auto
Static Property XMarker Auto

Bool CanEscape = False
ObjectReference CaptureAnchor

Event OnInit()
    Actor PlayerRef = Game.GetPlayer()

    ; 1. Mark captive state, prevent duplicate Acheron events, & broadcast ModEvent
    SC_IsPlayerCaptive.SetValueInt(1)
    CanEscape = False
    Acheron.DisableConsequence(True)
    PlayerRef.AddToFaction(SC_CaptiveFaction)
    Game.EnableFastTravel(False)
    SendModEvent("SimpleCaptivity_OnStateChanged", "Captured", 1.0)

    ; 2. Recover player from Acheron bleedout so they can move around camp
    Acheron.RescueActor(PlayerRef, True)

    ; 3. Drop an invisible anchor marker at capture spot for cell-change tethering
    CaptureAnchor = PlayerRef.PlaceAtMe(XMarker)

    ; 4. Move all non-quest items (including worn gear) into the hidden chest
    Acheron.RemoveAllItems(PlayerRef, SC_HiddenGearChestRef, abExcludeWorn = False)

    ; 5. Start real-time captivity timer
    Float Minutes = SC_CaptivityMinutes.GetValue()
    If Minutes <= 0.0
        Minutes = 5.0
    EndIf
    RegisterForSingleUpdate(Minutes * 60.0)
    Debug.Notification("You have been taken captive. Your gear has been confiscated.")
EndEvent

Event OnUpdate()
    ; Timer expired: unlock escape window and alert the player
    CanEscape = True
    Game.EnableFastTravel(True)
    Debug.MessageBox("Your captors are distracted. Make a run for it!")
EndEvent

Function HandleLocationChange()
    Actor PlayerRef = Game.GetPlayer()
    If !CanEscape
        ; Prevent escape before timer expires
        If CaptureAnchor != None
            PlayerRef.MoveTo(CaptureAnchor)
        EndIf
        Debug.Notification("Your captors drag you back...")
    Else
        ; Timer expired and player left the location: release and dump gear back
        FinishCaptivity()
    EndIf
EndFunction

Function FinishCaptivity()
    Actor PlayerRef = Game.GetPlayer()

    ; 1. Dump all confiscated gear back into the player's inventory
    If SC_HiddenGearChestRef != None
        SC_HiddenGearChestRef.RemoveAllItems(PlayerRef, abKeepOwnership = True)
    EndIf

    ; 2. Remove captive faction, reset globals, re-enable Acheron, and broadcast escape
    PlayerRef.RemoveFromFaction(SC_CaptiveFaction)
    SC_IsPlayerCaptive.SetValueInt(0)
    Acheron.DisableConsequence(False)
    Game.EnableFastTravel(True)
    SendModEvent("SimpleCaptivity_OnStateChanged", "Escaped", 0.0)

    ; 3. Clean up anchor marker and stop quest
    If CaptureAnchor != None
        CaptureAnchor.Delete()
        CaptureAnchor = None
    EndIf

    Debug.Notification("You have escaped captivity and recovered your gear.")
    Self.Stop()
EndFunction