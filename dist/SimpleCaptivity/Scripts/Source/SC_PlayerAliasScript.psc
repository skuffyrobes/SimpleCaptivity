Scriptname SC_PlayerAliasScript extends ReferenceAlias

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
    SC_CaptivityQuestScript MainQuest = GetOwningQuest() as SC_CaptivityQuestScript
    If MainQuest != None
        MainQuest.HandleLocationChange(akOldLoc, akNewLoc)
    EndIf
EndEvent

