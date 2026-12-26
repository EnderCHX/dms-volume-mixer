const assert = require('node:assert/strict');
const fs = require('node:fs');
const routes = new Function(fs.readFileSync(__dirname + '/../Routing.js', 'utf8') + '\nreturn routes')();
const node = serial => ({ properties: { 'object.serial': serial } });
const inputs = [ { ...node('351'), index: 17, sink: 4 }, { ...node('361'), index: 18, sink: 7 }, { ...node('404'), index: 19, sink: 4 } ];
const sinks = [{ index: 4, name: 'hdmi' }, { index: 7, name: 'usb' }];
assert.deepEqual(routes([node(361), node('351')], inputs, sinks),
    [{index: 18, output: 'usb'}, {index: 17, output: 'hdmi'}]);
assert.deepEqual(routes([null, {}, node(17), node('missing')], inputs, sinks), []);
assert.deepEqual(routes([node(351)], inputs, []), [{index: 17, output: undefined}]);
