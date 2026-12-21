;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 5
Scriptname QF_SC_CaptivityQuest_02000D61 Extends Quest Hidden

;BEGIN ALIAS PROPERTY SC_CaptivityMenuListenerAlias
;ALIAS PROPERTY TYPE ReferenceAlias
ReferenceAlias Property Alias_SC_CaptivityMenuListenerAlias Auto
;END ALIAS PROPERTY

;BEGIN ALIAS PROPERTY Player
;ALIAS PROPERTY TYPE ReferenceAlias
ReferenceAlias Property Alias_Player Auto
;END ALIAS PROPERTY

;BEGIN FRAGMENT Fragment_0
Function Fragment_0()
;BEGIN CODE
SC_CaptivityQuestScript CaptivityQuest = (Self as Quest) as SC_CaptivityQuestScript
If CaptivityQuest
	CaptivityQuest.HandleStageZero()
Else
	Debug.Trace("[SimpleCaptivity] Stage 0 fragment cannot find SC_CaptivityQuestScript", 2)
EndIf
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything between this and the begin comment
