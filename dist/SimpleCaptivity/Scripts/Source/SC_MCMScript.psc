Scriptname SC_MCMScript extends SKI_ConfigBase

GlobalVariable Property SC_CaptivityMinutes Auto

Float Property CaptivityMinutesDefault = 20.0 AutoReadOnly

Int _captivityDurationOid = -1
Float _captivityDurationValue = 20.0

Int Function GetVersion()
    Return 1
EndFunction

Event OnConfigInit()
    ModName = "Simple Captivity"
    Pages = new String[1]
    Pages[0] = "General"
    SyncFromGlobal()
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
EndEvent

Event OnOptionSliderOpen(Int option)
    If (option == _captivityDurationOid)
        SetSliderDialogStartValue(_captivityDurationValue)
        SetSliderDialogDefaultValue(CaptivityMinutesDefault)
        SetSliderDialogRange(1.0, 60.0)
        SetSliderDialogInterval(1.0)
    EndIf
EndEvent

Event OnOptionSliderAccept(Int option, Float value)
    If (option == _captivityDurationOid)
        Float clampedMinutes = ClampMinutes(value)
        _captivityDurationValue = clampedMinutes
        If (SC_CaptivityMinutes != None)
            SC_CaptivityMinutes.SetValue(clampedMinutes)
        EndIf
        SetSliderOptionValue(_captivityDurationOid, clampedMinutes, "{0} min")
    EndIf
EndEvent

Event OnOptionDefault(Int option)
    If (option == _captivityDurationOid)
        _captivityDurationValue = CaptivityMinutesDefault
        If (SC_CaptivityMinutes != None)
            SC_CaptivityMinutes.SetValue(CaptivityMinutesDefault)
        EndIf
        SetSliderOptionValue(_captivityDurationOid, CaptivityMinutesDefault, "{0} min")
    EndIf
EndEvent

Event OnOptionHighlight(Int option)
    If (option == _captivityDurationOid)
        SetInfoText("Set how long captivity lasts in minutes (1 to 60; default 20).")
    EndIf
EndEvent

Function SyncFromGlobal()
    If (SC_CaptivityMinutes != None)
        _captivityDurationValue = ClampMinutes(SC_CaptivityMinutes.GetValue())
    Else
        _captivityDurationValue = CaptivityMinutesDefault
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