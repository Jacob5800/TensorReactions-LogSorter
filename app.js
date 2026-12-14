const encoder = new TextEncoder();
const jobs = 'GLA PGL MRD LNC ARC CNJ THM CRP BSM ARM GSM LTW WVR ALC CUL MIN BTN FSH PLD MNK WAR DRG BRD WHM BLM ACN SMN SCH ROG NIN MCH DRK AST SAM RDM BLU GNB DNC RPR SGE VPR PCT BST'.split(' ');
const jobNames = 'Gladiator|Pugilist|Marauder|Lancer|Archer|Conjurer|Thaumaturge|Carpenter|Blacksmith|Armorer|Goldsmith|Leatherworker|Weaver|Alchemist|Culinarian|Miner|Botanist|Fisher|Paladin|Monk|Warrior|Dragoon|Bard|White Mage|Black Mage|Arcanist|Summoner|Scholar|Rogue|Ninja|Machinist|Dark Knight|Astrologian|Samurai|Red Mage|Blue Mage|Gunbreaker|Dancer|Reaper|Sage|Viper|Pictomancer|Beastmaster'.split('|');
const escapeRegex = text => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

function anonymize(text, previewOnly = false) {
  const people = new Map();
  const records = /(?:^|[|\s])((?:Owner Entity|Source|Target|Entity|Player|Caster)) Name:[ \t]*([^|\r\n]+?)\s*\|\s*(?:\1 )?ID:\s*(\d+)\s*\|\s*(?:\1 )?Content\s*ID:\s*0(?=\s*[|\r\n]|$)(?=([^\r\n]*))/gim;
  for (const match of text.matchAll(records)) {
    const [, role, raw, id, fields] = match;
    const name = raw.trim();
    const actor = Number(id);
    if (actor < 0x10000000 || actor >= 0x20000000 || !name || /^(nil|null|unknown)$/i.test(name)) continue;
    const jobField = new RegExp('\\|\\s*' + role + ' (?:Class\\s*Job|Job)(?:\\s*ID)?\\s*:\\s*([^|]+)', 'i');
    const value = fields.split(/\|\s*(?:Owner Entity|Source|Target|Entity|Player|Caster) Name:/i, 1)[0].match(jobField)?.[1]?.trim() ?? fields.match(/^\s*\|\s*(?:Class\s*Job|Job)(?:\s*ID)?\s*:\s*([^|]+)/i)?.[1]?.trim();
    const fromName = jobNames.findIndex(job => job.toLowerCase() === name.toLowerCase());
    const fromField = value && (jobs.includes(value.toUpperCase()) ? value.toUpperCase() :
      jobs[Number(value) - 1] ?? jobs[jobNames.findIndex(job => job.toLowerCase() === value.toLowerCase())]);
    const job = fromField || jobs[fromName] || (jobs.includes(name.toUpperCase()) ? name.toUpperCase() : undefined);
    const key = name.toLowerCase();
    if (!people.has(key) || job) people.set(key, { name, job });
  }
  const totals = new Map();
  const counters = new Map();
  for (const {job} of people.values()) totals.set(job, (totals.get(job) ?? 0) + 1);
  for (const person of people.values()) {
    const {job} = person;
    const number = (counters.get(job) ?? 0) + 1;
    counters.set(job, number);
    person.label = job && totals.get(job) === 1 ? job : (job ?? 'Player') + ' ' + number;
  }
  if (previewOnly) return { count: people.size, unknownJobs: totals.get(undefined) ?? 0 };
  const terms = [...people.values()].map(person => person.name).sort((a,b) => b.length-a.length);
  const pattern = terms.length ? new RegExp('(?<![\\p{L}\\p{N}])(?:' + terms.map(escapeRegex).join('|') + ')(?![\\p{L}\\p{N}])', 'giu') : null;
  if (pattern) text = text.replace(pattern, name => people.get(name.toLowerCase())?.label ?? name);
  return { text: text.replace(/(\bminionUuid\s*=\s*)[^|\r\n ]+/gi, '$1[redacted]'), count: people.size,
    unknownJobs: totals.get(undefined) ?? 0 };
}

const clean = value => String(value).replace(/[<>:"/\\|?*\x00-\x1f]/g, ' ').replace(/\s+/g,' ').trim().replace(/[. ]+$/,'') || 'Unknown';
const organizedCategories = new Set([
  'Alliance Raids', 'Beastmaster', 'Criterions', 'Deep Dungeons', 'Dungeons', 'Extreme',
  'Field Duties', 'Guildhest', 'Masked Carnivale', 'Non-Duties', 'Normal Raids', 'Other Duties',
  'PvP', 'Savage', 'Treasure Maps', 'Trials', 'Ultimate', 'Unreal', 'Variant'
]);

function existingFolder(file) {
  const parts = (file.webkitRelativePath ?? '').split('/');
  if (parts.some(part => part === '.' || part === '..')) return null;
  const start = parts.findIndex(part => organizedCategories.has(part));
  const folder = parts.slice(start, -1);
  if (start < 0 || !/^\d{2}-\d{2}-\d{4}$/.test(folder.at(-1) ?? '')) return null;
  const [category] = folder;
  const expectedDepth = category === 'Masked Carnivale' ? 2 : category === 'PvP' ? 4 : 3;
  if (folder.length !== expectedDepth || folder.some(part => !part)) return null;
  return { path: [...folder, file.name].map(clean).join('/'),
    detected: folder.length > 2 ? folder.at(-2) : category, source: 'Existing sorted folder', unresolved: null };
}

function route(file, text, index, catalog) {
  const raw = file.name.match(/^(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})-(\d+)-\d+(?: \(\d+\))?\.txt$/i);
  const meta = text.match(/\bmapID=(\d+)\s*\|\s*dutyName=([^|\r\n]+)\|\s*dutyType=([^|\r\n]+)/i);
  const id = raw?.[6] ?? meta?.[1];
  const stamp = text.match(/\brecordedUtc=(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})/);
  const time = raw ?? stamp;
  const date = time ? time[3] + '-' + time[2] + '-' + time[1] : 'Undated';
  const suffix = time ? time[4] + '.' + time[5] : String(index + 1);
  if (!id) {
    const organized = existingFolder(file);
    if (organized) return organized;
  }
  if (!id) return { path: 'Unknown Map/' + date + '/Log - ' + suffix + '.txt', unresolved: id ?? 'missing ID', id, detected: meta?.[2].trim(), source: 'Unknown map' };
  const existing = catalog.routes[id];
  const categories = { ultimate:'Ultimate', savage:'Savage', extreme:'Extreme', unreal:'Unreal',
    dungeon:'Dungeons', 'non-duty':'Non-Duties', other:'Other Duties', minstrel:'Other Duties' };
  const kind = meta?.[1] === id ? categories[meta[3].trim().toLowerCase()] : undefined;
  const [category, duty] = existing ?? (kind ? [kind, meta[2].trim()] :
    catalog.names[id] ? ['Non-Duties', catalog.names[id]] : ['Unknown Map', 'Map ' + id]);
  const folders = (existing ? duty.split('\\') : [duty]).map(clean);
  const leaf = folders.at(-1);
  const path = [category, ...(category === 'Masked Carnivale' ? [] : folders), date, date + ' - ' + leaf + ' - ' + suffix + '.txt'].join('/');
  return { path, unresolved: category === 'Unknown Map' ? id : null, id,
    detected: meta?.[1] === id ? meta[2].trim() : catalog.names[id] ?? duty,
    source: existing ? 'Catalog route' : kind ? 'Log metadata' : catalog.names[id] ? 'Territory name fallback' : 'Unknown map' };
}

const crcTable = Uint32Array.from({ length:256 }, (_, index) => {
  for (let bit = 0; bit < 8; bit++) index = (index >>> 1) ^ ((index & 1) ? 0xedb88320 : 0);
  return index;
});
function crc32(bytes) {
  let crc = 0xffffffff;
  for (const byte of bytes) crc = (crc >>> 8) ^ crcTable[(crc ^ byte) & 255];
  return (crc ^ 0xffffffff) >>> 0;
}
function zip(entries) {
  if (entries.length > 65535) throw new Error('Choose fewer than 65,536 files per export.');
  const local = [], central = [];
  let offset = 0, centralSize = 0;
  for (const {path, bytes} of entries) {
    const name = encoder.encode(path);
    const crc = crc32(bytes);
    const make = (size, signature) => {
      const header = new Uint8Array(size);
      const view = new DataView(header.buffer);
      view.setUint32(0, signature, true);
      return { header, u16: (i,v) => view.setUint16(i,v,true), u32: (i,v) => view.setUint32(i,v,true) };
    };
    const h = make(30, 0x04034b50), c = make(46, 0x02014b50);
    h.u16(4,20); h.u16(6,0x800); h.u16(12,33); h.u32(14,crc); h.u32(18,bytes.length); h.u32(22,bytes.length); h.u16(26,name.length);
    c.u16(4,20); c.u16(6,20); c.u16(8,0x800); c.u16(14,33); c.u32(16,crc); c.u32(20,bytes.length); c.u32(24,bytes.length); c.u16(28,name.length); c.u32(42,offset);
    local.push(h.header,name,bytes);
    central.push(c.header,name);
    offset += 30 + name.length + bytes.length;
    centralSize += 46 + name.length;
    if (offset + centralSize + 22 > 0xffffffff) throw new Error('Split the selection into smaller batches.');
  }
  const end = new Uint8Array(22), view = new DataView(end.buffer);
  view.setUint32(0,0x06054b50,true);
  view.setUint16(8,entries.length,true); view.setUint16(10,entries.length,true);
  view.setUint32(12,centralSize,true); view.setUint32(16,offset,true);
  return new Blob([...local,...central,end],{type:'application/zip'});
}

function exportBatches(files, limit = 2 * 1024 * 1024 * 1024) {
  const batches = [];
  let batch = [], size = 0;
  for (const file of files) {
    if (batch.length && (size + file.size > limit || batch.length === 65535)) {
      batches.push(batch);
      batch = [];
      size = 0;
    }
    batch.push(file);
    size += file.size;
  }
  if (batch.length) batches.push(batch);
  return batches;
}

if (typeof module !== 'undefined') module.exports = { anonymize, route, zip, exportBatches };

if (typeof document !== 'undefined') {
  const byId = id => document.getElementById(id);
  const drop = byId('drop'), button = byId('export'), status = byId('status'), report = byId('report');
  const downloads = byId("downloads");
  const preview = byId('preview');
  const previewButton = byId('preview-button');
  let selected = [], busy = false;
  function select(files) {
    if (busy) return;
    selected = Array.from(files).filter(file => /\.txt$/i.test(file.name) && !file.name.startsWith('.'));
    previewButton.disabled = button.disabled = !selected.length;
    downloads.replaceChildren();
    preview.replaceChildren();
    status.textContent = selected.length + ' logs selected.';
    report.replaceChildren();
  }
  for (const id of ['files','folder']) byId(id).addEventListener('change', event => select(event.target.files));
  drop.addEventListener('dragover', event => { event.preventDefault(); drop.classList.add('over'); });
  drop.addEventListener('dragleave', () => drop.classList.remove('over'));
  drop.addEventListener('drop', event => { event.preventDefault(); drop.classList.remove('over'); select(event.dataTransfer.files); });
  const anon = byId('anon');
  anon.addEventListener('change', () => {
    downloads.replaceChildren();
    preview.replaceChildren();
    report.replaceChildren();
    status.textContent = 'Preview again to apply the anonymization setting.';
  });

  function addText(parent, tag, value) {
    const element = document.createElement(tag);
    element.textContent = value;
    parent.append(element);
    return element;
  }

  function showDownloads(batches, redact) {
    downloads.replaceChildren();
    if (batches.length > 1) {
      const all = addText(downloads, 'button', 'Download all ' + batches.length + ' parts');
      all.addEventListener('click', async () => {
        for (const [index, batch] of batches.entries()) {
          if (!await downloadBatch(batch, index, batches.length, redact)) return;
          await new Promise(resolve => setTimeout(resolve, 1000));
        }
        status.textContent = 'Exported all ' + batches.length + ' parts. If only one ZIP downloaded, allow multiple downloads for this site in your browser and try again.';
      });
    }
    batches.forEach((batch, index) => {
      const part = addText(downloads, 'button', (batches.length === 1 ? 'Download ZIP' : 'Download part ' + (index + 1)) +
        ' (' + batch.length + ' logs)');
      part.addEventListener('click', () => downloadBatch(batch, index, batches.length, redact));
    });
  }

  button.addEventListener('click', () => {
    if (busy || !selected.length) return;
    const batches = exportBatches(selected);
    if (batches.length === 1) {
      downloadBatch(batches[0], 0, 1, anon.checked);
      return;
    }
    showDownloads(batches, anon.checked);
    status.textContent = 'Ready to export ' + batches.length + ' ZIPs. Download all of them at once or each part below.';
  });

  previewButton.addEventListener('click', async () => {
    if (busy || !selected.length) return;
    busy = previewButton.disabled = button.disabled = anon.disabled = true;
    downloads.replaceChildren();
    preview.replaceChildren();
    report.replaceChildren();
    const batches = exportBatches(selected);
    const redact = anon.checked;
    const folders = new Map(), routes = new Map();
    let scanned = 0, players = 0, unknownJobs = 0;

    try {
      for (const batch of batches) {
        for (const [index, file] of batch.entries()) {
          status.textContent = 'Previewing ' + (++scanned) + ' of ' + selected.length + '…';
          const text = await file.text();
          const item = route(file, text, index, window.logCatalog);
          const folder = item.path.slice(0, item.path.lastIndexOf('/'));
          folders.set(folder, (folders.get(folder) ?? 0) + 1);
          const mapRow = [item.id ?? (item.source === 'Existing sorted folder' ? '(not needed)' : '(missing)'), item.detected ?? '(unknown)',
            folder.slice(0, folder.lastIndexOf('/')), item.source].join('\t');
          routes.set(mapRow, (routes.get(mapRow) ?? 0) + 1);
          if (redact) {
            const result = anonymize(text, true);
            players += result.count;
            unknownJobs += result.unknownJobs;
          }
        }
      }

      status.textContent = 'Ready: ' + scanned + ' logs in ' + folders.size +
        ' folders across ' + batches.length + ' ZIP' + (batches.length === 1 ? '.' : 's.');
      addText(preview, 'p', redact
        ? (players - unknownJobs) + ' player labels will use jobs and ' + unknownJobs + ' will use numbered Player labels.'
        : 'Player name replacement is off.');

      const folderDetails = document.createElement('details');
      addText(folderDetails, 'summary', 'Destination folders (' + folders.size + ')');
      const list = addText(folderDetails, 'ul', '');
      for (const [folder, count] of [...folders].sort(([a], [b]) => a.localeCompare(b)))
        addText(list, 'li', count + ' · ' + folder);
      preview.append(folderDetails);

      const mapDetails = document.createElement('details');
      const fallbackCount = [...routes].filter(([row]) => !row.endsWith('\tCatalog route') && !row.endsWith('\tExisting sorted folder'))
        .reduce((sum, [, count]) => sum + count, 0);
      mapDetails.open = fallbackCount > 0;
      addText(mapDetails, 'summary', 'Map report (' + fallbackCount + ' logs used fallback routes)');
      const mapText = ['Map ID\tDetected duty or territory\tDestination\tRouting source\tLogs',
        ...[...routes].sort(([a], [b]) => a.localeCompare(b, undefined, { numeric: true }))
          .map(([row, count]) => row + '\t' + count)].join('\n');
      const copy = addText(mapDetails, 'button', 'Copy map report');
      const mapReport = addText(mapDetails, 'textarea', '');
      mapReport.value = mapText;
      mapReport.readOnly = true;
      mapReport.setAttribute('aria-label', 'Map routing report');
      copy.addEventListener('click', async () => {
        try {
          await navigator.clipboard.writeText(mapText);
          copy.textContent = 'Copied';
        } catch {
          mapReport.focus();
          mapReport.select();
          copy.textContent = 'Press Ctrl+C or Command+C';
        }
      });
      preview.append(mapDetails);

      showDownloads(batches, redact);
    } catch (error) {
      status.textContent = error.message;
    } finally {
      busy = previewButton.disabled = button.disabled = anon.disabled = false;
    }
  });

  async function downloadBatch(batch, part, total, redact) {
    if (busy) return;
    busy = previewButton.disabled = button.disabled = anon.disabled = true;
    for (const control of downloads.children) control.disabled = true;
    report.replaceChildren();
    try {
      const entries = [], paths = new Set(), unresolved = new Set();
      let players = 0, unknownJobs = 0;
      for (const [index,file] of batch.entries()) {
        status.textContent = 'Processing ' + (index + 1) + ' of ' + batch.length + '…';
        const text = await file.text();
        const item = route(file,text,index,window.logCatalog);
        if (item.unresolved) unresolved.add(item.unresolved);
        const basePath = total > 1 ? item.path.replace(/\.txt$/, ' - part ' + (part + 1) + '.txt') : item.path;
        let path = basePath, suffix = 1;
        while (paths.has(path.toLowerCase())) path = basePath.replace(/\.txt$/, ' (' + suffix++ + ').txt');
        paths.add(path.toLowerCase());
        const result = redact ? anonymize(text) : null;
        players += result?.count ?? 0;
        unknownJobs += result?.unknownJobs ?? 0;
        entries.push({path,bytes:result ? encoder.encode(result.text) : new Uint8Array(await file.arrayBuffer())});
      }
      const url = URL.createObjectURL(zip(entries));
      const link = document.createElement('a');
      link.href = url; link.download = 'TensorReactions-Logs' + (total > 1 ? '-part-' + (part + 1) + '-of-' + total : '') + '.zip'; link.click();
      setTimeout(() => URL.revokeObjectURL(url), 30000);
      status.textContent = 'Exported ' + entries.length + ' logs.' +
        (redact ? ' Replaced ' + players + ' player names across the batch.' : '');
      for (const message of [unknownJobs ? unknownJobs + ' player labels had no job available in the log.' : '',
        unresolved.size ? 'Unknown map IDs: ' + [...unresolved].join(', ') : '']) {
        if (!message) continue;
        const li = document.createElement('li');
        li.textContent = message;
        report.append(li);
      }
      return true;
    } catch (error) {
      status.textContent = error.message;
      return false;
    } finally {
      busy = anon.disabled = false;
      previewButton.disabled = button.disabled = !selected.length;
      for (const control of downloads.children) control.disabled = false;
    }
  }
}
