Scriptname SC_PlayerAliasScript extends ReferenceAlias

Event OnPlayerLoadGame()
    SC_CaptivityQuestScript MainQuest = GetOwningQuest() as SC_CaptivityQuestScript
    If MainQuest != None
        MainQuest.OnSaveLoaded()
    EndIf
EndEvent

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
    SC_CaptivityQuestScript MainQuest = GetOwningQuest() as SC_CaptivityQuestScript
    If MainQuest != None
        MainQuest.HandleLocationChange(akOldLoc, akNewLoc)
    EndIf
EndEvent

