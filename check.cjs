const assert = require('node:assert/strict');
const fs = require('node:fs');
const { anonymize, route, zip } = require('./app');
global.window = {};
require('./catalog');
const source = 'Source Name: Sample One | Source ID: 268435457 | Source ContentID: 0 | Source Job: 23 | Target Name: Sample Two | Target ID: 268435458 | Target Content ID: 0 | Target Job: Bard\nEntity Name: Stage Object | Entity ID: 1073741824 | Entity ContentID: 0\nSample One / Sample Two\nminionUuid=secret';
const result = anonymize(source);
assert.equal(result.count, 2);
assert.match(result.text, /BRD 1 \/ BRD 2/);
assert.match(result.text, /Stage Object/);
assert.doesNotMatch(result.text, /Sample|secret/);
assert.equal(anonymize('Entity Name: Unknown Job | Entity ID: 268435459 | Entity ContentID: 0').unknownJobs, 1);
const inputs = [
  route({name:'20261208-1501-884-1.txt'}, '', 0, window.logCatalog),
  route({name:'20261208-1501-0-1.txt'}, '', 0, window.logCatalog),
  route({name:'20261208-1501-99999-1.txt'}, '', 0, window.logCatalog)
];
assert.match(inputs[0].path, /^Dungeons\/the Grand Cosmos\/08-12-2026\//i);
assert.equal(inputs[1].unresolved, null);
assert.ok(inputs[1].path.startsWith('Non-Duties/Map 0/'));
assert.equal(route({name:'other.txt'}, '', 0, window.logCatalog).unresolved, 'missing ID');
assert.ok(route({name:'other.txt'}, 'mapID=0 | dutyName=Unknown | dutyType=other', 0, window.logCatalog).path.startsWith('Non-Duties/Map 0/'));
assert.equal(inputs[2].unresolved, '99999');
zip([{path:inputs[0].path,bytes:Buffer.from(result.text)}]).arrayBuffer().then(buffer =>
  fs.writeFileSync(process.argv[2], Buffer.from(buffer)));
