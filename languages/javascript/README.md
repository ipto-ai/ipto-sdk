# IPTO Network for JavaScript and TypeScript

Requires Node.js 18+ and `ipto-network` on `PATH`. From your application,
run `npm install /path/to/ipto-sdk/languages/javascript`. This ESM package
includes TypeScript declarations. Run `ipto-network login` interactively
in your terminal. The CLI manages credentials and inherits `IPTO_NETWORK_ENV`.

```js
import { Client } from '@ipto-ai/network';

const client = new Client();
console.log(await client.requests());
console.log(await client.draft('listing.json')); // Local preview
// After reviewing the preview:
// await client.draft('listing.json', true);
```

Every method launches the CLI directly and returns a `Promise<Json>`.

| Methods | Behavior |
| --- | --- |
| `me()`, `profile()`, `listings()` | Read membership, profile or listings. |
| `requests()`, `request(id)`, `responses()` | Read requests and responses. |
| `drives()`, `offers()`, `orders()` | Read the corresponding collection. |
| `draft(file, confirm = false)` | Preview or save a private draft. |
| `submit(id, updatedAt, confirm = false)` | Preview or submit a draft using the exact `updated_at` from `listings()`. |
| `respond(id, file, confirm = false)` | Preview or send a response. |
| `logout()` | Immediately revoke the shared CLI session and clear its credential. |

Only boolean `true` confirms. Use regular JSON files up to 16 KiB. Arguments
starting with `-` are rejected; use `./-name.json` for such a filename.
Calls reject with `TypeError` for invalid arguments or `NetworkError` for
CLI and JSON errors. Output is limited to 16 MiB per stream and error messages
include at most 1,024 stderr characters. Check state before retrying a write.

Run `npm test` in this directory for offline tests.
