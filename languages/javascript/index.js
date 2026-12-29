import { execFile } from 'node:child_process';
import { promisify } from 'node:util';

const execute = promisify(execFile);

export class NetworkError extends Error {
  name = 'NetworkError';
}

function value(input) {
  if (typeof input !== 'string' || !input || input.startsWith('-') || input.includes('\0')) {
    throw new TypeError('Expected a nonempty argument without NUL or a leading dash');
  }
  return input;
}

async function run(args, confirm = false) {
  if (typeof confirm !== 'boolean') throw new TypeError('confirm must be a boolean');
  if (confirm) args.push('--confirm');

  let result;
  try {
    const pending = execute('ipto-network', args, { windowsHide: true, maxBuffer: 16 * 1024 * 1024 });
    pending.child.stdin?.end();
    result = await pending;
  } catch (error) {
    const detail = error.stderr?.slice(0, 1024).trim() || 'Check the CLI installation and PATH';
    throw new NetworkError(`ipto-network failed (${error.code ?? error.signal}): ${detail}`);
  }
  try {
    return JSON.parse(result.stdout);
  } catch {
    throw new NetworkError('Invalid JSON from ipto-network');
  }
}

export class Client {
  me() { return run(['me']); }
  profile() { return run(['profile']); }
  listings() { return run(['listings']); }
  requests() { return run(['requests']); }
  async request(id) { return run(['request', value(id)]); }
  responses() { return run(['responses']); }
  drives() { return run(['drives']); }
  offers() { return run(['offers']); }
  orders() { return run(['orders']); }

  async draft(file, confirm = false) {
    return run(['draft', value(file)], confirm);
  }

  async submit(id, updatedAt, confirm = false) {
    return run(['submit', value(id), '--updated-at', value(updatedAt)], confirm);
  }

  async respond(id, file, confirm = false) {
    return run(['respond', value(id), value(file)], confirm);
  }

  logout() { return run(['logout']); }
}
