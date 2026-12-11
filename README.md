# TensorReactions Log Sorter

Open index.html locally or serve this folder as a static GitHub Pages site. There are no dependencies or uploads. Choose files or use Choose folder for the full Logs directory.

The bundled catalog contains explicit routes from the Windows organizer and territory names from its map catalog. The browser uses filename IDs first and falls back to embedded metadata. Organized inputs without a raw filename use the metadata timestamp in UTC. Map ID 0 goes to Non-Duties/Map 0. Unresolved files go into Unknown Map. ZIP exports keep duplicate names distinct.

Name replacement uses ContentID 0 and the player entity ID range. When a job is present in the record or already used as the name, the exporter uses its abbreviation. Otherwise it uses a numbered Player label. The exporter also redacts minionUuid. Free-form text and other identifiers may remain. Review the export before sharing.

To check the implementation, run node check.cjs with a temporary ZIP output path. Update catalog.js when the organizer's routes or territory names change.

## Run locally

1. On the [GitHub repository](https://github.com/Jacob5800/TensorReactions-LogSorter), open **Code** and choose **Download ZIP**.
2. Extract the ZIP to a folder on your device. Keep index.html, app.js, catalog.js, and style.css together.
3. Open index.html in your browser. Choose your logs and click **Download sorted ZIP**. Use **Preview export** if you want to inspect the routes and anonymization totals first.

No installation is required. Once downloaded, the tool works offline. If your browser blocks clipboard access for local pages, select the map report and copy it manually.
