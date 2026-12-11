# TensorReactions Log Sorter

Open index.html locally or serve this folder as a static GitHub Pages site. There are no dependencies or uploads. Choose files or use Choose folder for the full Logs directory.

The bundled catalog contains explicit routes from the Windows organizer and territory names from its map catalog. The browser uses filename IDs first and falls back to embedded metadata. Organized inputs without a raw filename use the metadata timestamp in UTC. Unresolved files go into Unknown Map. ZIP exports keep duplicate names distinct.

Name replacement uses ContentID 0 and the player entity ID range. When a job is present in the record or already used as the name, the exporter uses its abbreviation. Otherwise it uses a numbered Player label. The exporter also redacts minionUuid. Free-form text and other identifiers may remain. Review the export before sharing.

To check the implementation, run node check.cjs with a temporary ZIP output path. Update catalog.js when the organizer's routes or territory names change.
