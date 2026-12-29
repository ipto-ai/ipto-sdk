#!/usr/bin/env node
import { setTimeout as wait } from 'node:timers/promises';
import { pathToFileURL } from 'node:url';

const base = 'https://network.ipto.ai/api/v1';
const connect = 'https://network.ipto.ai/connect';

// Only the initiating client holds device_code and access_token.
export async function run(send, present, sleep = wait) {
  const device = await send('/auth/device', { client: 'ipto-sdk' });
  if (device.verification_uri !== connect ||
      !/^[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{4}$/.test(device.user_code) ||
      !Number.isSafeInteger(device.interval) || device.interval < 1 ||
      !Number.isSafeInteger(device.expires_in) || device.expires_in < 1) {
    throw Error('Unexpected device challenge');
  }
  const deadline = Date.now() + device.expires_in * 1000;
  present(connect, device.user_code);
  let delay = device.interval * 1000;
  while (Date.now() + delay < deadline) {
    await sleep(delay);
    if (Date.now() >= deadline) break;
    let token;
    try {
      const grant = await send('/auth/token', { device_code: device.device_code });
      if (grant.token_type !== 'Bearer' || !/^[\w-]{43}$/.test(grant.access_token)) {
        throw Error('Unexpected grant');
      }
      token = grant.access_token;
    } catch (err) {
      if (err.status === 400 && err.code === 'authorization_pending') continue;
      if (err.status !== 429 || err.code !== 'slow_down') throw err;
      delay += 5000;
      continue;
    }
    try {
      const account = await send('/me', undefined, token);
      return { can_list: account.can_list, can_respond: account.can_respond };
    } finally {
      await send('/auth/logout', {}, token);
    }
  }
  throw Error('Challenge expired');
}

async function http(path, body, token) {
  const headers = { Accept: 'application/json' };
  if (body) headers['Content-Type'] = 'application/json';
  if (token) headers.Authorization = `Bearer ${token}`;
  const res = await fetch(base + path, {
    method: body ? 'POST' : 'GET', headers, body: JSON.stringify(body),
    redirect: 'error', credentials: 'omit', signal: AbortSignal.timeout(15000)
  });
  const data = await res.json();
  if (!res.ok) throw Object.assign(Error('Request failed'), { status: res.status, code: data.error });
  return data;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  if (process.argv.length !== 3 || process.argv[2] !== '--live' || !process.stdout.isTTY) {
    console.error('For offline examples run node api/check.mjs. Live use requires --live in a private terminal.');
    process.exitCode = 1;
  } else {
    try {
      console.log(await run(http, (uri, code) => {
        console.log(`Open ${uri} and enter ${code} yourself. Never share it. Check the app and organization before approving.`);
      }));
    } catch (err) {
      console.error('Device example failed. Check rollout and connectivity. Verify sign-out if authorized.', err.status ?? '');
      process.exitCode = 1;
    }
  }
}
