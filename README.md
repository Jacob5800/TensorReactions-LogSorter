# TensorReactions Log Sorter

Open index.html locally or serve this folder as a static GitHub Pages site. There are no dependencies or uploads. Choose files or use Choose folder for the full Logs directory.

The bundled catalog contains explicit routes from the Windows organizer and territory names from its map catalog. The browser uses filename IDs first and falls back to embedded metadata. Organized inputs without a raw filename use the metadata timestamp in UTC. Map ID 0 goes to Non-Duties/Map 0. Unresolved files go into Unknown Map. ZIP exports keep duplicate names distinct.

Name replacement uses ContentID 0 and the player entity ID range. When a job is present in the record or already used as the name, the exporter uses its abbreviation. Otherwise it uses a numbered Player label. The exporter also redacts minionUuid. Free-form text and other identifiers may remain. Review the export before sharing.

To check the implementation, run node check.cjs with a temporary ZIP output path. Update catalog.js when the organizer's routes or territory names change.

## Run locally

The local version sorts your TensorReactions Logs folder in place on Windows. It runs automatically each time you sign in, and it downloads the latest sorter first, so you never need to open the web page or update it yourself.

1. On the [GitHub repository](https://github.com/Jacob5800/TensorReactions-LogSorter), open **Code** and choose **Download ZIP**. Extract it anywhere.
2. Find your TensorReactions Logs folder, usually `Documents\Bots\FFXIVMinion64\LuaMods\TensorReactions\Logs`.
3. Open PowerShell in the extracted `local` folder and run the installer. Use your own Logs path:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1 -LogsRoot "C:\Users\<you>\Documents\Bots\FFXIVMinion64\LuaMods\TensorReactions\Logs"
   ```

   This copies the sorter to `%LOCALAPPDATA%\TensorCore\ReplayOrganizer` and adds a scheduled task named **TensorReactions Debug Log Organizer**. The task runs hidden one minute after you sign in.
4. To sort straight away, run:

   ```powershell
   Start-ScheduledTask -TaskName 'TensorReactions Debug Log Organizer'
   ```

5. You can delete the extracted ZIP afterwards.

On each run, `Update-And-Run.ps1` downloads the newest `Sort-TensorReactionLogs.ps1`, `map-names.tsv` and itself from this repository. Then it sorts the logs into category and duty folders named `DD-MM-YYYY - Duty name - HH.mm` (slashes and colons are not allowed in Windows file names). If you are offline, it uses the last downloaded copy. After sorting, it removes identical duplicate logs. It also permanently deletes logs older than 30 days in the Guildhest, Non-Duties, PvP, Unreal and Trials folders. They do not go to the Recycle Bin, so copy out any you want to keep. A log of each run is written to `tensorreaction-log-sorter.log` in the install folder.

To uninstall, run `Unregister-ScheduledTask -TaskName 'TensorReactions Debug Log Organizer'` and delete `%LOCALAPPDATA%\TensorCore\ReplayOrganizer`.
