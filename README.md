# Simple Captivity

An [Acheron](https://www.nexusmods.com/skyrimspecialedition/mods/108159) consequence add-on for Skyrim Special Edition that triggers a lightweight, timed captivity scenario when defeated by human enemies (bandits, necromancers, or Forsworn). Available on [Nexus](https://www.nexusmods.com/skyrimspecialedition/mods/201777).

This mod must not contain adult content.

## Features

-  **Seamless Defeat Transition:** On defeat in combat, your captors stand down, fast travel is disabled, and all non-quest items (including equipped gear) are confiscated into a hidden storage container.
-  **Location Tethering:** Attempting to leave the capture location before your timer expires results in your captors dragging you back to their camp, mine, dungeon, or evil lair.
-  **Timed Escape & Gear Recovery:** Once the real-time captivity timer expires (default: **20 minutes**), a pop-up alerts you that your captors are distracted. Run far enough away from the capture location to escape and recover all confiscated gear. The remaining time is saved and resumes when the save is loaded; time outside the game does not count.
- **Early Escape Chance**: Attempting to leave the capture location before your timer expires rolls against a configurable early escape chance (default: 25%). If the roll succeeds, you slip away early and recover your gear. If it fails, your captors drag you back.
- **Fight Back:** Hitting a captor with a weapon or hostile magic causes nearby captors to attack. Captivity continues until you escape; if an escape attempt fails, the captors stand down again.
- **In-Game MCM Configuration:** Configure captivity duration from 1–60 minutes (defaults to 20) and early escape chance from 0 to 40% (defaults to 25%) in-game via SkyUI's Mod Configuration Menu (MCM).
-   **Localization**: All player-facing pop-ups and MCM strings use ESP Message records and SkyUI translation files (Interface/Translations/SimpleCaptivity_<LANGUAGE>.txt).
- ESL flagged

## Requirements

-  **Skyrim Special Edition / Anniversary Edition**
- [SKSE64](https://skse.silverlock.org/)
- [powerofthree's Papyrus Extender](https://www.nexusmods.com/skyrimspecialedition/mods/22854) (6.1.1 or later)
- [Acheron](https://www.nexusmods.com/skyrimspecialedition/mods/108159)
- [SkyUI](https://www.nexusmods.com/skyrimspecialedition/mods/12604) *(for MCM support)*

## Installation

1. Install **Simple Captivity** using your preferred mod manager (**Vortex** or **Mod Organizer 2**) and enable `SimpleCaptivity.esp`.
2. In-game, open **MCM > Acheron**, ensure **Enabled** and **Consequences** are both checked, and verify **Simple Captivity** is enabled under **Hostile** events.

## Configuration

-  **MCM Menu (Recommended):** Open **System > Mod Configuration > Simple Captivity** to adjust:
-  **Captivity Duration (Minutes):**  `1` to `60` minutes (defaults to `20`).
-  **Escape Attempt Chance:**  `0%` to `40%` (defaults to `25%`).
-  **Console Fallback:** Open the console (`~`) and run:

```text
set SC_CaptivityMinutes to 20
set SC_EscapeAttemptChance to 25
```
---

## Modder Integration & SKSE Events
**Simple Captivity** broadcasts captivity and escape state transitions globally via SKSE `SendModEvent` and exposes Global Variables and a Faction so other mods can react when the player is captured, escapes, or fails an early escape attempt.

### SKSE ModEvent API

**Event Name:**  `SimpleCaptivity_OnStateChanged`

| `strArg` (`String`) | `numArg` (`Float`) | `sender` (`Form`) | When Fired |
| --- | --- | --- | --- |
| `"Captured"` | `1.0` | `SC_CaptivityQuest` | Fired when the player is defeated and taken captive. |
| `"EscapeFailed"` | `2.0` | `SC_CaptivityQuest` | Fired when the player tries to leave before the timer expires, does not escape early (dice roll fails or escape chance is set to 0%), and is moved back to `CaptureAnchor`. |
| `"Escaped"` | `0.0` | `SC_CaptivityQuest` | Fired when captivity ends via escape (early roll or after the timer expires) and gear is returned. |

### Captive Action Events (v1.4.0+)

| **Event Name** | **strArg (String)** | **numArg (Float)** | **When Fired** |
| --- | --- | --- | --- |
| `SimpleCaptivity_OnFailedPickpocket` | `""` | `4.0` | Fired when the player fails a pickpocket attempt while sneaking during captivity. |
| `SimpleCaptivity_OnCaptorAttacked` | `""` | `6.0` | Fired when the player hits an eligible captor with a weapon or hostile magic while captive (subject to a short cooldown between triggers). |
| `SimpleCaptivity_OnChestOpened` | `""` | `7.0` | Fired when the player opens a container while captive (outside a sneak-pickpocket attempt). |

### Example Listener Script (Papyrus)

```papyrus
Scriptname MyMod_CaptivityListener extends Quest

Event OnInit()
	RegisterForModEvent("SimpleCaptivity_OnStateChanged", "OnSimpleCaptivityStateChanged")
	RegisterForModEvent("SimpleCaptivity_OnFailedPickpocket", "OnSimpleCaptivityFailedPickpocket")
	RegisterForModEvent("SimpleCaptivity_OnCaptorAttacked", "OnSimpleCaptivityCaptorAttacked")
	RegisterForModEvent("SimpleCaptivity_OnChestOpened", "OnSimpleCaptivityChestOpened")
EndEvent

Event OnSimpleCaptivityStateChanged(String asEventName, String asState, Float afValue, Form akSender)
	If asState == "Captured" ; or afValue == 1.0
		; Player was just taken captive
	ElseIf asState == "EscapeFailed" ; or afValue == 2.0
		; Player attempted to escape but failed in the attempt
	ElseIf asState == "Escaped" ; or afValue == 0.0
		; Player escaped captivity and recovered gear
	EndIf
EndEvent

Event OnSimpleCaptivityFailedPickpocket(String asEventName, String asStrArg, Float afNumArg, Form akSender)
	; Player failed a pickpocket attempt while captive (afNumArg == 4.0)
EndEvent

Event OnSimpleCaptivityCaptorAttacked(String asEventName, String asStrArg, Float afNumArg, Form akSender)
	; Player hit a captor while captive (afNumArg == 6.0)
EndEvent

Event OnSimpleCaptivityChestOpened(String asEventName, String asStrArg, Float afNumArg, Form akSender)
	; Player opened a container while captive (afNumArg == 7.0)
EndEvent
```

### Soft-Dependency Checks (No Hard Master Required)

Third-party mods can query the player's captivity state directly without adding `SimpleCaptivity.esp` as a master:

*  **Captive State Global (`SC_IsPlayerCaptive` — `0x000D63`):**  `0` = Not captive, `1` = Currently captive.

```papyrus
GlobalVariable IsCaptiveGlobal = Game.GetFormFromFile(0x000D63, "SimpleCaptivity.esp") as GlobalVariable
If IsCaptiveGlobal && IsCaptiveGlobal.GetValueInt() == 1
	; Player is currently captive
EndIf
```

*  **Duration Global (`SC_CaptivityMinutes` — `0x000003`):** Float storing captivity duration in real-world minutes (1.0 to 60.0).

*  **Escape Chance Global (`SC_EscapeAttemptChance` — `0x000D6A`):** Float storing the configured percentage chance (0.0 to 40.0%) effective cap.

``` papyrus
GlobalVariable EscapeChanceGlobal = Game.GetFormFromFile(0x000D6A, "SimpleCaptivity.esp") as GlobalVariable
```

*  **Captive Faction (`SC_CaptiveFaction`):** Applied to the player while captive and removed when captivity ends.
---

## Development Workflow

To stage local Papyrus .psc changes into Skyrim's Data folder and package compiled .pex scripts, .esp, Acheron .yaml, and translation files for release, run:

```powershell
.\stage.bat
.\build.bat
```

When updating an existing save during captivity from a version that used an absolute timer, the captivity timer restarts at the configured duration.

The quest's stage 0 fragment must remain bound in the ESP: it calls `SC_CaptivityQuestScript.HandleStageZero` to start the captivity checks. Before running `build.bat`, make sure the Creation Kit copy of the ESP retains that binding and both quest scripts are compiled: the build copies them over the repository files.

Release builds reject third-party ESP references. Verify in Creation Kit or xEdit that the only masters are `Skyrim.esm` and `Update.esm`.

## Changelog

## Fixed in 1.5.4 - 2026-12-29

- Fixed an edge case where the player can be defeated and never gets back up. When this happens and no eligible captor is found, Acheron's default teleport consequence starts, even if teleportation is disabled or its weight is zero. If it cannot start, the player is rescued instead.

## 1.5.1 - 2026-12-18

### Changed
- Removed brittle combat mechanics and replaced with functions from Papyrus Extender. 
- Removed unnecessary wait time on kneeling animation at the start of captivity.
- Added powerofthree's Papyrus Extender 6.1.1 or later as a requirement.

### Fixed
- Preserved remaining captivity time across save loads and game restarts.
- Stopped nearby captor combat and restored pacification before failed-escape events after fighting back.

## 1.5.0 - 2026-12-15

### Added
- Added `VampireFaction` to `SC_CaptiveFaction` so vampire encounters can trigger and support captivity alongside bandits, forsworn, and necromancers.

### Changed
- Set `SC_CaptiveFaction` interfaction relations to `Friend` (up from `Neutral`) for `BanditFaction`, `ForswornFaction`, `VampireFaction`, and `WarlockFaction` to prevent captors from turning hostile or scanning around when activating (`E`) during captivity.
- Gated captivity start on eligible captor factions, releasing the player through Acheron and stopping the captivity quest if no nearby hostile belongs to one of the configured captor factions. This prevents awkward situations where the player is taken captive by unsupported enemy factions.

### v1.4.0

- Added three new SKSE `ModEvent` triggers while captive:
  - `SimpleCaptivity_OnFailedPickpocket` (`4.0`)
  - `SimpleCaptivity_OnCaptorAttacked` (`6.0`)
  - `SimpleCaptivity_OnChestOpened` (`7.0`)
- Removed hard-coded fight initiation against captors in favor of `SimpleCaptivity_OnCaptorAttacked`, leaving combat response up to mod authors.
- Safe to update mid-save from `v1.3.0` (recommended while outside of captivity).

### v1.3.0

- Replaced MCM Helper with a native SkyUI `SKI_ConfigBase` MCM (`SC_MCMScript`) and flagged SimpleCaptivity.esp as ESL.

- Added `SC_EscapeAttemptChance` (default 25%, clamped to 40%) for early escape rolls on location change, firing `SimpleCaptivity_OnStateChanged` with "EscapeFailed" (2.0) when dragged back to CaptureAnchor and "Escaped" (0.0) on escape.
- Moved player-facing notifications into ESP Message records and SkyUI translation files (Interface/Translations/SimpleCaptivity_ENGLISH.txt) for translator support.

### v1.2.2

- Edge Case Bug Fix: Tightened state guards when taken captive during the util_wait period. Safe to update on an existing save.

### v1.2.1

- Edge Case Bug Fix: Fixed an issue where previous captors remained non-hostile after player escape. Simplified script logic. Safe to update on an existing save.

### v1.2.0

- Fight Back: Support captive fighting back against captors for freedom. Attacks cause them to immediately turn hostile.

### v1.1.1

- Edge Case Bug: Fixed variable lookup (IsCasting instead of IsCastingDual), which previously errored out silently.

### v1.1.0

- Player Kneels and Followers Fight: Added a protected kneeling state on defeat while active followers fight nearby hostiles. If your allies clear the threats or the standoff window runs out, you stand back up without entering captivity; if your followers fall while hostiles remain, you are taken captive.

- Tether & Escape Fixes: Added protection against duplicate location-change prompts right at the edge of a cell change and cleaned up captivity state, combat, and actor pacification when captivity ends.

### v1.0.0

Initial release.
