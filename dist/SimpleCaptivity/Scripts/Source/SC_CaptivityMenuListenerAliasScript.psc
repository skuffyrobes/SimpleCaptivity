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
	If asMenuName != "ContainerMenu" || !IsCaptiveActive()
		Return
	EndIf

	Actor PlayerRef = Game.GetPlayer()
	If PlayerRef == None
		Return
	EndIf

	ResetPickpocketState()

	If PlayerRef.IsSneaking()
		bInPickpocketMenu = True
	Else
		CaptivityQuest.HandleChestOpened()
	EndIf
EndEvent

Event OnMenuClose(String asMenuName)
	If asMenuName == "ContainerMenu" && bInPickpocketMenu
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

Bool Function HasNearbyHostileOrAlertedActor(Actor akPlayer, Float afRadius)
	If akPlayer == None || afRadius <= 0.0
		Return False
	EndIf

	Actor[] NearbyActors = PO3_SKSEFunctions.GetActorsByProcessingLevel(0)
	If NearbyActors == None
		Return False
	EndIf

	WorldSpace PlayerWorld = akPlayer.GetWorldSpace()
	Cell PlayerCell = akPlayer.GetParentCell()
	Int i = 0
	While i < NearbyActors.Length
		Actor Candidate = NearbyActors[i]
		If Candidate != None && Candidate != akPlayer && !Candidate.IsDead() && !Candidate.IsPlayerTeammate()
			If (PlayerWorld != None && Candidate.GetWorldSpace() == PlayerWorld) || (PlayerWorld == None && Candidate.GetParentCell() == PlayerCell)
				If Candidate.GetDistance(akPlayer) <= afRadius
					If Candidate.IsInCombat() || Candidate.IsAlerted() || Candidate.IsHostileToActor(akPlayer)
						Return True
					EndIf
				EndIf
			EndIf
		EndIf
		i += 1
	EndWhile

	Return False
EndFunction