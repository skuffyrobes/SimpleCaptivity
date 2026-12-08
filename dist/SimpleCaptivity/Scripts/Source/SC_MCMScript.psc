Scriptname SC_MCMScript extends SKI_ConfigBase

GlobalVariable Property SC_CaptivityMinutes Auto
GlobalVariable Property SC_EscapeAttemptChance Auto

Float Property CaptivityMinutesDefault = 20.0 AutoReadOnly
Float Property EscapeChanceDefault = 25.0 AutoReadOnly
Float Property EscapeChanceMax = 40.0 AutoReadOnly

Int _captivityDurationOid = -1
Float _captivityDurationValue = 20.0

Int _escapeChanceOid = -1
Float _escapeChanceValue = 25.0

Int Function GetVersion()
	Return 1
EndFunction

Event OnConfigInit()
	ModName = "Simple Captivity"
	Pages = new String[1]
	Pages[0] = "General"
	SyncFromGlobal()
EndEvent

Event OnVersionUpdate(Int a_version)
	OnConfigInit()
EndEvent

Event OnGameReload()
	parent.OnGameReload()
	SyncFromGlobal()
EndEvent

Event OnPageReset(String page)
	SetCursorFillMode(TOP_TO_BOTTOM)
	AddHeaderOption("Captivity Settings")
	_captivityDurationOid = AddSliderOption( \
		"Captivity Duration", \
		_captivityDurationValue, \
		"{0} min" \
	)
	_escapeChanceOid = AddSliderOption( \
		"Early Escape Chance", \
		_escapeChanceValue, \
		"{0}%" \
	)
EndEvent

Event OnOptionSliderOpen(Int option)
	If (option == _captivityDurationOid)
		SetSliderDialogStartValue(_captivityDurationValue)
		SetSliderDialogDefaultValue(CaptivityMinutesDefault)
		SetSliderDialogRange(1.0, 60.0)
		SetSliderDialogInterval(1.0)
	ElseIf (option == _escapeChanceOid)
		SetSliderDialogStartValue(_escapeChanceValue)
		SetSliderDialogDefaultValue(EscapeChanceDefault)
		SetSliderDialogRange(0.0, EscapeChanceMax)
		SetSliderDialogInterval(5.0)
	EndIf
EndEvent

Event OnOptionSliderAccept(Int option, Float value)
	If (option == _captivityDurationOid)
		Float clampedMinutes = ClampMinutes(value)
		_captivityDurationValue = clampedMinutes
		If (SC_CaptivityMinutes != None)
			SC_CaptivityMinutes.SetValue(clampedMinutes)
			Debug.Trace("[SimpleCaptivity] MCM updated SC_CaptivityMinutes to " + SC_CaptivityMinutes.GetValue())
		Else
			Debug.Trace("[SimpleCaptivity] ERROR: SC_CaptivityMinutes property is None on SC_MCMScript!")
		EndIf
		SetSliderOptionValue(_captivityDurationOid, clampedMinutes, "{0} min")
	ElseIf (option == _escapeChanceOid)
		Float clampedChance = ClampPercent(value)
		_escapeChanceValue = clampedChance
		If (SC_EscapeAttemptChance != None)
			SC_EscapeAttemptChance.SetValue(clampedChance)
			Debug.Trace("[SimpleCaptivity] MCM updated SC_EscapeAttemptChance to " + SC_EscapeAttemptChance.GetValue())
		Else
			Debug.Trace("[SimpleCaptivity] ERROR: SC_EscapeAttemptChance property is None on SC_MCMScript!")
		EndIf
		SetSliderOptionValue(_escapeChanceOid, clampedChance, "{0}%")
	EndIf
EndEvent

Event OnOptionDefault(Int option)
	If (option == _captivityDurationOid)
		_captivityDurationValue = CaptivityMinutesDefault
		If (SC_CaptivityMinutes != None)
			SC_CaptivityMinutes.SetValue(CaptivityMinutesDefault)
		EndIf
		SetSliderOptionValue(_captivityDurationOid, CaptivityMinutesDefault, "{0} min")
	ElseIf (option == _escapeChanceOid)
		_escapeChanceValue = EscapeChanceDefault
		If (SC_EscapeAttemptChance != None)
			SC_EscapeAttemptChance.SetValue(EscapeChanceDefault)
		EndIf
		SetSliderOptionValue(_escapeChanceOid, EscapeChanceDefault, "{0}%")
	EndIf
EndEvent

Event OnOptionHighlight(Int option)
	If (option == _captivityDurationOid)
		SetInfoText("How long captivity lasts before escape unlocks (1 to 60 min; default 20).")
	ElseIf (option == _escapeChanceOid)
		SetInfoText("Odds of slipping free early when changing locations before the timer ends (0% to 40%; default 25%).")
	EndIf
EndEvent

Function SyncFromGlobal()
	If (SC_CaptivityMinutes != None)
		_captivityDurationValue = ClampMinutes(SC_CaptivityMinutes.GetValue())
	Else
		_captivityDurationValue = CaptivityMinutesDefault
	EndIf

	If (SC_EscapeAttemptChance != None)
		_escapeChanceValue = ClampPercent(SC_EscapeAttemptChance.GetValue())
	Else
		_escapeChanceValue = EscapeChanceDefault
	EndIf
EndFunction

Float Function ClampMinutes(Float minutes)
	If (minutes < 1.0)
		Return 1.0
	ElseIf (minutes > 60.0)
		Return 60.0
	EndIf
	Return minutes
EndFunction

Float Function ClampPercent(Float percent)
	If (percent < 0.0)
		Return 0.0
	ElseIf (percent > EscapeChanceMax)
		Return EscapeChanceMax
	EndIf
	Return percent
EndFunction