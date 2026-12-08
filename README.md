# Simple Captivity

An [Acheron](https://nexusmods.com) consequence add-on for Skyrim Special Edition that triggers a lightweight, timed captivity scenario when defeated by human enemies (bandits, warlocks, and Forsworn). The mod is available for download on [Nexus](https://www.nexusmods.com/skyrimspecialedition/mods/201777).

## Features

* **Seamless Defeat Transition:** On defeat in combat, your captors stand down, fast travel is disabled, and all non-quest items (including equipped gear) are confiscated into a hidden storage container.
* **Location Tethering:** Attempting to leave the capture location before your timer expires results in your captors dragging you back to your capture spot.
* **Timed Escape & Gear Recovery:** Once the real-time captivity timer expires (default: **20 minutes**), a pop-up alerts you that your captors are distracted. You can then run away. Run far enough and you escape your captors and recover all confiscated gear.
* **In-Game MCM Configuration:** Adjust the captivity duration between **1 and 60 minutes** anytime via SkyUI's Mod Configuration Menu.

## Requirements

* **Skyrim Special Edition / Anniversary Edition**
* **[SKSE64](https://silverlock.org)**
* **[Acheron](https://nexusmods.com)**
* **[SkyUI](https://nexusmods.com)** *(for MCM support)*
* **[MCM Helper](https://nexusmods.com)** *(recommended for in-game slider configuration)*

## Installation

1. Install **Simple Captivity** using your preferred mod manager (**Vortex** or **Mod Organizer 2**) and enable `SimpleCaptivity.esp`.
2. In-game, open MCM > Acheron, ensure Enabled and Consequences are both checked, and verify Simple Captivity is enabled under Hostile events.

## Configuration

* **MCM Menu (Recommended):** Open **System > Mod Configuration > Simple Captivity** and set **Captivity Duration (Minutes)** from `1` to `60` minutes (defaults to `20`).
* **Console Fallback:** If playing without MCM Helper, open the console (`~`) and run:
  ```text
  set SC_CaptivityMinutes to 20
  ```

---

## Modder Integration & SKSE Events

**Simple Captivity** broadcasts state transitions globally via SKSE `SendModEvent` and exposes Global Variables and a Faction so other mods can react when the player is captured or escapes.

### SKSE ModEvent API

* **Event Name:** `SimpleCaptivity_OnStateChanged`

| Event Name | `strArg` (`String`) | `numArg` (`Float`) | `sender` (`Form`) | When Fired |
| :--- | :--- | :--- | :--- | :--- |
| `SimpleCaptivity_OnStateChanged` | `"Captured"` | `1.0` | `SC_CaptivityQuest` | Fired immediately when the player is defeated and taken captive. |
| `SimpleCaptivity_OnStateChanged` | `"Escaped"` | `0.0` | `SC_CaptivityQuest` | Fired when the captivity timer expires and the player leaves the location to recover their gear. |

#### Example Listener Script (Papyrus)

```papyrus
Scriptname MyMod_CaptivityListener extends Quest

Event OnInit()
    RegisterForModEvent("SimpleCaptivity_OnStateChanged", "OnSimpleCaptivityStateChanged")
EndEvent

Event OnSimpleCaptivityStateChanged(String asEventName, String asState, Float afValue, Form akSender)
    If asState == "Captured" ; or afValue == 1.0
        ; Player was just taken captive
    ElseIf asState == "Escaped" ; or afValue == 0.0
        ; Player escaped captivity and recovered gear
    EndIf
EndEvent
```

### Soft-Dependency Checks (No Hard Master Required)

Third-party mods can query the player's captivity state directly without adding `SimpleCaptivity.esp` as a master:

* **Captive State Global (`SC_IsPlayerCaptive` — `0x000D63`):** `0` = Not captive, `1` = Currently captive.
  ```papyrus
  GlobalVariable IsCaptiveGlobal = Game.GetFormFromFile(0x000D63, "SimpleCaptivity.esp") as GlobalVariable
  If IsCaptiveGlobal && IsCaptiveGlobal.GetValueInt() == 1
      ; Player is currently captive
  EndIf
  ```
* **Duration Global (`SC_CaptivityMinutes` — `0x000003`):** Float storing the configured captivity duration in real-world minutes.
* **Captive Faction (`SC_CaptiveFaction`):** Applied to the player while captive and removed upon escape.

---

## Development Workflow

To pull the latest `.esp`, compiled `.pex` scripts, `.psc` sources, Acheron `.yaml`, and MCM `config.json` from Skyrim's `Data` folder into this repository, run the sync script from the project root in PowerShell:

```powershell
.\sync_from_data.bat
.\build_release.bat
```

## Changelog

### v1.0.0

* Initial release

### v1.1.0
* Player Kneels and Followers Fight: Added a protected kneeling state on defeat while active followers fight nearby hostiles. If your allies clear the threats or the standoff window runs out, you stand back up without entering captivity; if your followers fall while hostiles remain, you are taken captive.
* **Tether & Escape Fixes:** Added protection against duplicate location-change prompts right at the edge of a cell change and cleaned up captivity state, combat, and actor pacification when captivity ends.

### v1.1.1
* Edge Case Fight Back Bug: Looking for var IsCasting instead of IsCastingDual which errored out silently.

### v1.2.0

* Fight Back: Support captive fighting back against captors for freedom. Attacks cause them to immediately turn hostile.

### v1.2.1

* Edge Case Bug Fix: In some cases previous captors after player escape remained non-hostile. Simplified script and fixed bug. OK to update on a current save.

### v1.2.2

* Edge Case Bug Fix: Tightened guards around state when taken captive just in case something happens during util_wait period. OK to update on a current save.

### v1.3.0

* Fixed bug where activate/interact (E key) made captor hostile.
* Deprecated MCM Helper for SKI_ConfigBase in order to ESL flag the esp.


