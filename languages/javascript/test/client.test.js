import assert from 'node:assert/strict';
import { copyFileSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { delimiter, join } from 'node:path';
import { after, test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { Client, NetworkError } from '../index.js';

const root = mkdtempSync(fileURLToPath(new URL('./fake-', import.meta.url)));
const original = { ...process.env };
after(() => {
  for (const key of ['PATH', 'IPTO_NETWORK_ENV', 'NODE_OPTIONS']) {
    if (original[key] === undefined) delete process.env[key];
    else process.env[key] = original[key];
  }
  rmSync(root, { recursive: true, force: true });
});

const windows = process.platform === 'win32';
const fake = join(root, windows ? 'fake.cjs' : 'ipto-network');
writeFileSync(join(root, 'package.json'), '{"type":"commonjs"}');
writeFileSync(fake, `#!/usr/bin/env node
const args = process.argv.slice(${windows ? 1 : 2});
if (process.platform === 'win32') args[0] = require('node:path').basename(args[0]);
const fs = require('node:fs');
if (args[1] === 'fail') {
  fs.writeSync(2, 'failure'.repeat(4096));
  process.exit(7);
}
fs.writeSync(1, args[1] === 'invalid' ? 'invalid' : JSON.stringify([process.env.IPTO_NETWORK_ENV, args]));
process.exit(0);
`, { mode: 0o755 });
if (windows) {
  // Load the fake before Node attempts to open a script named after the command.
  copyFileSync(process.execPath, join(root, 'ipto-network.exe'));
  process.env.NODE_OPTIONS = `--require="${fake.replaceAll('\\', '/')}"`;
}
process.env.PATH = root + delimiter + process.env.PATH;
process.env.IPTO_NETWORK_ENV = 'offline';
const client = new Client();

test('commands, literal arguments and environment', async () => {
  for (const name of 'me profile listings requests responses drives offers orders logout'.split(' ')) {
    assert.deepEqual(await client[name](), ['offline', [name]]);
  }
  const id = 'a b; $(echo injected) & "quoted"';
  assert.deepEqual(await client.request(id), ['offline', ['request', id]]);
});

test('only explicit true confirms', async () => {
  const file = 'my data & more.json';
  for (const [name, args, expected] of [
    ['draft', [file], ['draft', file]],
    ['submit', ['id', 't'], ['submit', 'id', '--updated-at', 't']],
    ['respond', ['id', file], ['respond', 'id', file]],
  ]) {
    assert.deepEqual(await client[name](...args), ['offline', expected]);
    assert.deepEqual(await client[name](...args, true), ['offline', [...expected, '--confirm']]);
    await assert.rejects(client[name](...args, 'false'), TypeError);
  }
});

test('rejects option injection', async () => {
  await assert.rejects(client.draft('--confirm'), TypeError);
  await assert.rejects(client.submit('id', '--confirm'), TypeError);
  await assert.rejects(client.respond('--confirm', 'data.json'), TypeError);
});

test('bounded errors and invalid JSON', async () => {
  await assert.rejects(client.request('fail'), error =>
    error instanceof NetworkError && /7.*failure/.test(error.message) && error.message.length < 1100);
  await assert.rejects(client.request('invalid'), /Invalid JSON/);
});
