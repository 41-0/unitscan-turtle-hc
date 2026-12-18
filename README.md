# UnitScan Turtle-HC

An unofficial fork of [RetroCro/unitscan-turtle-hc](https://github.com/RetroCro/unitscan-turtle-hc) for Turtle WoW's 1.12-compatible addon interface (`11200`). It scans for dangerous elites, rares, and other named units, with a built-in list for each supported zone.

## Installation

Extract this fork and place the `unitscan-turtle-hc` folder in `Interface/AddOns`. If you download a GitHub source archive, rename the extracted folder so the path is `Interface/AddOns/unitscan-turtle-hc/unitscan-turtle-hc.toc`. Restart the client or reload the UI.

Keep one copy of the addon installed. Upgrading in the same folder keeps your saved settings, ignored names, and custom targets.

## Controls

| Control | Action |
| --- | --- |
| Minimap button, left-click | Toggle the settings window |
| Minimap button, right-click | Toggle scanning globally. The icon dims when scanning is disabled |
| Minimap button, left-drag | Move it anywhere on screen and save its position |
| Settings or Ignored Mobs title, left-drag | Move the window and save its position |
| Alert plate, left-click | Target the displayed unit |
| Alert plate, Ctrl + left-drag | Move the alert stack |
| Ignore | Dismiss the alert and add the name to the ignored list |
| Snooze | Dismiss and suppress alerts for this mob name for the configured duration |
| `/unitscan options` | Toggle the settings window |
| `/unitscan on`, `/unitscan off`, `/unitscan toggle` | Set or toggle global scanning and report the resulting state in chat |
| `/unitscan` | List custom and zone targets |
| `/unitscan name` | Add or remove a custom scan target |
| `/unitscan add` | Register the selected target in your current zone |
| `/unitscantarget` | Target the most recently detected unit if its name is eligible |

Use **Add Mob** in settings to enter a mob and zone name manually. The zone field starts with your current zone. Custom zone entries are saved across sessions and scanned only in their registered zone. Use the zone name as displayed in game.

Open **Added Mobs** in settings to view custom registrations by zone and remove individual entries.

The minimap button starts below the minimap. MinimapButtonBag can collect it. Use Ctrl + right-click to release it from the bag.

## Settings

| Setting | Default |
| --- | --- |
| Enable scanning | On |
| Pause scanning throughout combat | Off |
| Show character model | On, for the newest visible alert |
| Screen flash | On |
| Play warning sound | On |
| Warning sound | `Sound\Interface\RaidWarning.wav` |
| Alert scale | 1.0 |
| Minimum display time | 10 seconds |
| Snooze duration | 5 minutes |

Checkboxes apply immediately. Click **Apply** to save edits to the MPQ sound path, scale, or minimum display time. A blank sound field restores the default path.
The three legacy warning sounds are no longer bundled. If your saved warning sound points to one of those files, clear the field and click **Apply** to restore the game client sound.

Snooze duration can be set from 1 to 999 minutes with **Apply**. Active snoozes last until their timer expires or the UI reloads.

Each plate has its own timer. After its minimum time, the plate disappears when a scan stops finding its unit. While scanning is paused, the addon checks for disappearance when scanning resumes. Turning scanning off clears all alerts immediately.

Open **Ignored Mobs** to add or remove exact names. Name matching is case-insensitive and applies to both custom targets and the [zone target list](zonetargets.lua). A custom target is consumed after its first match. To scan for it again, add it again using `/unitscan name`. Zone targets refresh when the zone changes or 90 seconds after a zone hit.

## Compatibility

The scanner briefly selects units with `TargetByName` and then restores the user's target. Other addons can react to these brief target changes. **Scanning pauses automatically during Auto Shot, wand Shoot, and melee Auto Attack.** Enable **Pause scanning throughout combat** to also suppress scans for the entire time your character is in combat. Scanning resumes when the pause conditions clear if scanning is enabled.

## Credits and licensing

- [shirsig/unitscan-vanilla](https://github.com/shirsig/unitscan-vanilla) is the original Vanilla scanner.
- The original Hardcore README credits [GryllsAddons/unitscan-turtle](https://github.com/GryllsAddons/unitscan-turtle) for the Turtle WoW version.
- [RetroCro/unitscan-turtle-hc](https://github.com/RetroCro/unitscan-turtle-hc) provided the Hardcore fork used as this project's base.

See [NOTICE.md](NOTICE.md) for the status of upstream code and bundled assets before publishing a release.

## Shared mob lists

On clients with `ImportFile` and `ExportFile`, Ignored Mobs and entries from **Add Mob** or `/unitscan add` share `Imports/UnitScanTurtleHC_Mobs.txt` across accounts using the same client folder. On each account's first load, existing entries are merged into the file. Changes are saved when you add or remove entries. An account that is already logged in loads the shared list on UI reload or its next list edit.

Clients without these APIs keep using account-local SavedVariables. Scan settings, snoozes, and temporary targets from `/unitscan <name>` are account-local or session-local as before.

Both mob lists are sorted by zone and then by name. Ignored Mobs shows the zone where each name was registered and lists older entries without zone information last. Ignoring a name still applies in all zones. Update all clients using the shared file before adding new ignore entries with zone information.

## Dangerous Mobs

The **Dangerous Mobs** screen lists 27 predefined high-risk mobs, including Dark Rider, Son of Arugal and King Mosh. Add or remove entries by zone, or use `/unitscan danger` with a selected target to register it in your current zone. Dangerous mobs are scanned in their registered zones, including mobs absent from the normal zone list. Ignore and Snooze also apply to dangerous mobs.

Dangerous alerts have a dark-red plate, red pulsing border and distinct sound (default `Sound\interface\PVPFlagTakenMono.wav`). Change the danger sound in the Dangerous Mobs screen. Leave the field empty and click Apply to restore the default. The existing sound toggle controls both sounds; their ten-second cooldowns are independent.

Customizations are shared via `Imports/UnitScanTurtleHC_DangerousMobs.txt` if ImportFile and ExportFile are available; otherwise they are stored per account.

Version 1.6.2 adds Faladar Starsplinter in Felwood to existing dangerous mob lists. The shared dangerous mob file is upgraded to USD2, so update all clients that share that file.

Version 1.6.3 adds Larnaea in Moonwhisper Coast to existing dangerous mob lists and upgrades the shared list format to USD3. Update all clients that share that file.
