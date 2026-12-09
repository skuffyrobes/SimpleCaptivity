Scriptname SC_CaptivityMenuListenerAliasScript extends ReferenceAlias

SC_CaptivityQuestScript Property CaptivityQuest Auto
GlobalVariable Property SC_IsPlayerCaptive Auto

Bool bInPickpocketMenu = False
Bool bHandledCurrentAttempt = False
Bool bPendingPickpocketCheck = False

Event OnInit()
    RegisterMenus()
EndEvent

Event OnPlayerLoadGame()
    RegisterMenus()
EndEvent

Function RegisterMenus()
    RegisterForMenu("GiftMenu")
    RegisterForMenu("ContainerMenu")
EndFunction

Bool Function IsCaptiveActive()
    Return CaptivityQuest != None && SC_IsPlayerCaptive != None && SC_IsPlayerCaptive.GetValueInt() == 1
EndFunction

Function ResetPickpocketState()
    bInPickpocketMenu = False
    bHandledCurrentAttempt = False
    bPendingPickpocketCheck = False
EndFunction

Event OnMenuOpen(String asMenuName)
    If !IsCaptiveActive()
        Return
    EndIf

    Actor PlayerRef = Game.GetPlayer()
    If PlayerRef == None
        Return
    EndIf

    If asMenuName == "GiftMenu"
        ResetPickpocketState()
        If PlayerRef.IsSneaking()
            bInPickpocketMenu = True
        EndIf

    ElseIf asMenuName == "ContainerMenu"
        CaptivityQuest.HandleChestOpened()
    EndIf
EndEvent

Event OnMenuClose(String asMenuName)
    If asMenuName == "GiftMenu" && bInPickpocketMenu
        bInPickpocketMenu = False

        If bHandledCurrentAttempt
            Return
        EndIf

        Actor PlayerRef = Game.GetPlayer()
        If PlayerRef != None && IsCaptiveActive()
            If HasNearbyHostileOrAlertedActor(PlayerRef, 200.0)
                bHandledCurrentAttempt = True
                CaptivityQuest.HandleFailedPickpocket()
            Else
                bPendingPickpocketCheck = True
                RegisterForSingleUpdate(0.25)
            EndIf
        EndIf
    EndIf
EndEvent

Event OnUpdate()
    If !bPendingPickpocketCheck
        Return
    EndIf

    bPendingPickpocketCheck = False

    If !IsCaptiveActive() || bHandledCurrentAttempt
        Return
    EndIf

    Actor PlayerRef = Game.GetPlayer()
    If PlayerRef == None
        Return
    EndIf

    If HasNearbyHostileOrAlertedActor(PlayerRef, 150.0)
        bHandledCurrentAttempt = True
        CaptivityQuest.HandleFailedPickpocket()
    EndIf
EndEvent

Bool Function IsEligibleHostileOrAlerted(Actor akActor, Actor akPlayer)
    If akActor == None || akActor == akPlayer || akActor.IsDead() || akActor.IsPlayerTeammate()
        Return False
    EndIf
    Return akActor.IsHostileToActor(akPlayer) || akActor.IsInCombat() || akActor.IsAlerted()
EndFunction

Bool Function HasNearbyHostileOrAlertedActor(Actor akPlayer, Float afRadius)
    Int i = 0
    While i < 25
        Actor Cand = Game.FindRandomActorFromRef(akPlayer, afRadius)
        If IsEligibleHostileOrAlerted(Cand, akPlayer)
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction