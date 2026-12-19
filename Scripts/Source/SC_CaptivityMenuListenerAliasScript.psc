Scriptname SC_CaptivityMenuListenerAliasScript extends ReferenceAlias

SC_CaptivityQuestScript Property CaptivityQuest Auto
GlobalVariable Property SC_IsPlayerCaptive Auto

Bool bInPickpocketMenu = False
Bool bHandledCurrentAttempt = False
Bool bPendingPickpocketCheck = False
Actor PickpocketTarget
Bool bTargetWasAlerted = False
Bool bTargetWasHostile = False
Bool bTargetWasTargetingPlayer = False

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
	PickpocketTarget = None
	bTargetWasAlerted = False
	bTargetWasHostile = False
	bTargetWasTargetingPlayer = False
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
		PickpocketTarget = Game.GetCurrentCrosshairRef() as Actor
		If PickpocketTarget == None || PickpocketTarget.IsDead() || PickpocketTarget.IsPlayerTeammate()
			PickpocketTarget = FindNearbyPickpocketTarget(PlayerRef)
		EndIf

		If PickpocketTarget != None
			bTargetWasAlerted = PickpocketTarget.IsAlerted()
			bTargetWasHostile = PickpocketTarget.IsHostileToActor(PlayerRef)
			bTargetWasTargetingPlayer = PickpocketTarget.GetCombatTarget() == PlayerRef
		EndIf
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
			If IsPickpocketTargetReactingToPlayer(PlayerRef)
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

	If IsPickpocketTargetReactingToPlayer(PlayerRef)
		bHandledCurrentAttempt = True
		CaptivityQuest.HandleFailedPickpocket()
	EndIf
EndEvent

Bool Function IsPickpocketTargetReactingToPlayer(Actor akPlayer)
	If akPlayer == None || PickpocketTarget == None || PickpocketTarget.IsDead()
		Return False
	EndIf

	If akPlayer.IsDetectedBy(PickpocketTarget)
		Return True
	EndIf

	If !bTargetWasAlerted && PickpocketTarget.IsAlerted()
		Return True
	EndIf

	If !bTargetWasHostile && PickpocketTarget.IsHostileToActor(akPlayer)
		Return True
	EndIf

	If !bTargetWasTargetingPlayer && PickpocketTarget.GetCombatTarget() == akPlayer
		Return True
	EndIf

	Return False
EndFunction

Actor Function FindNearbyPickpocketTarget(Actor akPlayer)
	If akPlayer == None
		Return None
	EndIf

	Actor[] NearbyActors = PO3_SKSEFunctions.GetActorsByProcessingLevel(0)
	If NearbyActors == None
		Return None
	EndIf

	WorldSpace PlayerWorld = akPlayer.GetWorldSpace()
	Cell PlayerCell = akPlayer.GetParentCell()
	Actor ClosestActor
	Float ClosestDistance = 201.0
	Int i = 0
	While i < NearbyActors.Length
		Actor Candidate = NearbyActors[i]
		If Candidate != None && Candidate != akPlayer && !Candidate.IsDead() && !Candidate.IsPlayerTeammate()
			If (PlayerWorld != None && Candidate.GetWorldSpace() == PlayerWorld) || (PlayerWorld == None && Candidate.GetParentCell() == PlayerCell)
				Float Distance = Candidate.GetDistance(akPlayer)
				If Distance < ClosestDistance
					ClosestActor = Candidate
					ClosestDistance = Distance
				EndIf
			EndIf
		EndIf
		i += 1
	EndWhile

	Return ClosestActor
EndFunction