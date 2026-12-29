#!/usr/bin/env node
// Offline regression tests for the supplier contract and the interactive example.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { run } from './example.mjs';

const api = JSON.parse(readFileSync(new URL('./openapi.json', import.meta.url)));
assert.equal(api.openapi, '3.1.0');
assert.deepEqual(api.servers, [{ url: 'https://network.ipto.ai/api/v1' }]);
assert.deepEqual(api.security, [{ deviceBearer: [] }]);
const scheme = api.components.securitySchemes.deviceBearer;
assert.equal(scheme.type, 'http');
assert.equal(scheme.scheme, 'bearer');

function resolve(node) {
  if (!node.$ref) return node;
  assert.match(node.$ref, /^#\/components\/(schemas|responses)\/\w+$/);
  const target = node.$ref.slice(2).split('/').reduce((obj, key) => obj[key], api);
  assert.ok(target, node.$ref);
  return target;
}
function walk(value) {
  if (!value || typeof value !== 'object') return;
  resolve(value);
  for (const key of value.required instanceof Array ? value.required : []) {
    assert.ok(Object.hasOwn(value.properties, key), key);
  }
  Object.values(value).forEach(walk);
}
walk(api);

// Independent operation inventory: path, input, success status and output.
const inventory = [
  ['/auth/device', 'DeviceStart', 200, 'DeviceChallenge'],
  ['/auth/token', 'DevicePoll', 200, 'DeviceToken'],
  ['/auth/logout', 'LogoutInput', 200, 'LogoutResult'],
  ['/me', null, 200, 'Account'],
  ['/profile', null, 200, 'Profile'],
  ['/listings', null, 200, 'Listing[]'],
  ['/listings', 'ListingInput', 201, 'DraftResult'],
  ['/listings/{id}/submit', 'SubmitInput', 200, 'SubmitResult'],
  ['/requests', null, 200, 'RequestCard[]'],
  ['/requests/{id}', null, 200, 'RequestDetail'],
  ['/requests/{id}/respond', 'ResponseInput', 201, 'SentResult'],
  ['/responses', null, 200, 'SupplierResponse[]'],
  ['/offers', null, 200, 'Offer[]'],
  ['/orders', null, 200, 'SupplyOrder[]'],
  ['/drives', null, 200, 'Drive[]']
];
const json = entry => resolve(entry).content['application/json'].schema;
const names = new Set();
for (const [path, input, status, output] of inventory) {
  const op = api.paths[path][input ? 'post' : 'get'];
  assert.ok(op.operationId && !names.has(op.operationId));
  names.add(op.operationId);
  const anonymous = ['/auth/device', '/auth/token'].includes(path);
  assert.deepEqual(op.security ?? api.security, anonymous ? [] : api.security);
  if (path.includes('{id}')) {
    const [id] = op.parameters;
    assert.deepEqual([id.name, id.in, id.required, id.schema.type], ['id', 'path', true, 'string']);
  }
  if (input) {
    assert.equal(op.requestBody.required, true);
    assert.equal(json(op.requestBody).$ref, `#/components/schemas/${input}`);
  } else assert.equal(op.requestBody, undefined);
  const result = json(op.responses[status]);
  if (output.endsWith('[]')) assert.equal(result.type, 'array');
  assert.equal((result.items ?? result).$ref, `#/components/schemas/${output.replace('[]', '')}`);
  const codes = [status, 413, 500, anonymous ? 429 : 401];
  if (input) codes.push(400, 415);
  if (!path.startsWith('/auth/') && path !== '/me') codes.push(403);
  if (path.includes('{id}')) codes.push(404, ...(input ? [409] : []));
  assert.deepEqual(Object.keys(op.responses).sort(), codes.map(String).sort());
  for (const code of codes.filter(c => c >= 400)) {
    assert.ok(resolve(json(op.responses[code])).properties.error.enum.length);
  }
}
assert.equal(Object.values(api.paths).flatMap(Object.keys).length, names.size);

// Exercise the JSON Schema keywords used by these fixtures; no remote resolution.
function valid(schema, value) {
  const rule = resolve(schema);
  const type = value === null ? 'null' : Array.isArray(value) ? 'array' : typeof value;
  if (![rule.type].flat().some(t => t === type || (t === 'integer' && Number.isInteger(value)))) return false;
  if (rule.enum && !rule.enum.includes(value)) return false;
  if (type === 'number') return Number.isFinite(value) &&
    !(value < rule.minimum || value > rule.maximum);
  if (type === 'string') return !(value.length < rule.minLength || value.length > rule.maxLength) &&
    (!rule.pattern || new RegExp(rule.pattern).test(value));
  if (type === 'array') return value.every(item => valid(rule.items, item));
  if (type !== 'object') return true;
  return (rule.required ?? []).every(k => Object.hasOwn(value, k)) &&
    Object.entries(value).every(([key, item]) => {
      const field = rule.properties?.[key] ?? rule.additionalProperties;
      return field === undefined || field === true || (field !== false && valid(field, item));
    });
}
const test = (name, value, expected = true) =>
  assert.equal(valid(api.components.schemas[name], value), expected, name);
for (const client of ['ipto-sdk', 'ipto-network']) test('DeviceStart', { client });
test('DeviceStart', { client: 'unknown' }, false);
test('DevicePoll', { device_code: 'short' }, false);
const draft = { name: 'Example corpus', kind: 'dataset', modality: 'text', summary: 'Public domain prose',
  languages: ['en'], regions: ['global'], personal_data: 'none', rights_basis: 'public_terms' };
test('ListingInput', draft);
for (const patch of [{ name: ' ' }, { name: 'x'.repeat(161) }, { status: 'listed' },
  { summary: 'x'.repeat(301) }, { languages: 'en' }, { regions: ['unknown'] }, { modality: 'Text' }]) {
  test('ListingInput', { ...draft, ...patch }, false);
}
test('SubmitInput', {}, false);
test('SubmitInput', { updated_at: '2026-01-01T00:00:00.000Z' });
test('ResponseInput', { note: 'Available', price: null, listing_id: null });
test('ResponseInput', { note: 'Available', price: 0, currency: 'INR' });
for (const patch of [{ note: ' ' }, { note: 'x'.repeat(4001) }, { price: -1 }, { price: '2' },
  { price_unit: 'x'.repeat(41) }, { currency: 'XXX' }, { extra: true }]) {
  test('ResponseInput', { note: 'Available', ...patch }, false);
}

const challenge = { device_code: 'd'.repeat(43), user_code: 'ABCD-2345',
  verification_uri: 'https://network.ipto.ai/connect', expires_in: 900, interval: 5 };
const token = 't'.repeat(43);
const steps = [
  ['/auth/device', { client: 'ipto-sdk' }, 200, challenge],
  ['/auth/token', { device_code: challenge.device_code }, 400, { error: 'authorization_pending' }],
  ['/auth/token', { device_code: challenge.device_code }, 429, { error: 'slow_down' }],
  ['/auth/token', { device_code: challenge.device_code }, 200,
    { access_token: token, token_type: 'Bearer', expires_at: '2027-01-01T00:00:00.000Z' }],
  ['/me', undefined, 200, {
    user: { id: 'u', name: 'Example', email: 'example@example.org', status: 'active' },
    member: { org_id: 'o', org_name: 'Example', role: 'owner', org_status: 'active' },
    vocab: { kind: {}, modality: {}, regions: {}, languages: {}, rights_basis: {}, personal_data: {} },
    can_list: true, can_respond: true
  }, token],
  ['/auth/logout', {}, 200, { signed_out: true }, token]
];
async function mock(path, body, bearer) {
  const [route, expected, status, result, auth] = steps.shift();
  assert.deepEqual([path, body, bearer], [route, expected, auth]);
  const op = api.paths[path][body ? 'post' : 'get'];
  if (body) assert.ok(valid(json(op.requestBody), body));
  assert.ok(valid(json(op.responses[status]), result));
  if (status >= 400) throw Object.assign(Error(), { status, code: result.error });
  return result;
}
const delays = [], presented = [];
const flags = await run(mock, (...args) => presented.push(args), ms => delays.push(ms));
assert.deepEqual(flags, { can_list: true, can_respond: true });
assert.deepEqual(presented, [[challenge.verification_uri, challenge.user_code]]);
assert.deepEqual(delays, [5000, 5000, 10000]);
assert.equal(steps.length, 0);
await assert.rejects(run(async () => ({ ...challenge, verification_uri: 'https://example.org/connect' }),
  assert.fail), /Unexpected device challenge/);
console.log(`OK: ${names.size} operations, request fixtures and simulated device flow (offline)`);
