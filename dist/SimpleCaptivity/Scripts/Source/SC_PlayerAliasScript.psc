Scriptname SC_PlayerAliasScript extends ReferenceAlias

Event OnInit()
    RegisterForCaptorHits()
EndEvent

Event OnPlayerLoadGame()
    RegisterForCaptorHits()
    SC_CaptivityQuestScript MainQuest = GetOwningQuest() as SC_CaptivityQuestScript
    If MainQuest != None
        MainQuest.OnSaveLoaded()
    EndIf
EndEvent

Function RegisterForCaptorHits()
    PO3_Events_Alias.RegisterForWeaponHit(Self)
    PO3_Events_Alias.RegisterForMagicHit(Self)
EndFunction

Event OnWeaponHit(ObjectReference akTarget, Form akSource, Projectile akProjectile, Int aiHitFlagMask)
    HandleCaptorHit(akTarget)
EndEvent

Event OnMagicHit(ObjectReference akTarget, Form akSource, Projectile akProjectile)
    Spell HitSpell = akSource as Spell
    If HitSpell != None && !HitSpell.IsHostile()
        Return
    EndIf
    Scroll HitScroll = akSource as Scroll
    If HitScroll != None && !IsHostileScroll(HitScroll)
        Return
    EndIf
    HandleCaptorHit(akTarget)
EndEvent

Bool Function IsHostileScroll(Scroll akScroll)
    Int i = 0
    While i < akScroll.GetNumEffects()
        MagicEffect Effect = akScroll.GetNthEffectMagicEffect(i)
        If Effect != None && (Effect.IsEffectFlagSet(1) || Effect.IsEffectFlagSet(4))
            Return True
        EndIf
        i += 1
    EndWhile
    Return False
EndFunction

Function HandleCaptorHit(ObjectReference akTarget)
    SC_CaptivityQuestScript MainQuest = GetOwningQuest() as SC_CaptivityQuestScript
    If MainQuest != None
        MainQuest.HandleCaptorAttacked(akTarget as Actor)
    EndIf
EndFunction

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
    SC_CaptivityQuestScript MainQuest = GetOwningQuest() as SC_CaptivityQuestScript
    If MainQuest != None
        MainQuest.HandleLocationChange(akOldLoc, akNewLoc)
    EndIf
EndEvent

