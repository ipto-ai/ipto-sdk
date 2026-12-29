# IPTO Network for PHP

Requires PHP 8.1+ with `proc_open` enabled and `ipto-network` on `PATH`.
From your application, register this directory as a Composer path repository:

```sh
composer config repositories.ipto path /path/to/ipto-sdk/languages/php
composer require 'ipto-ai/network:@dev'
```

Run `ipto-network login` interactively as the same OS user that runs PHP.
The CLI manages credentials and inherits `IPTO_NETWORK_ENV`.

```php
<?php
require 'vendor/autoload.php';

$client = new Ipto\Network\Client();
print_r($client->requests());
print_r($client->draft('listing.json')); // Local preview
// After reviewing the preview:
// $client->draft('listing.json', confirm: true);
```

Each call launches the CLI directly and returns decoded JSON, with objects
represented as associative arrays.

| Methods | Behavior |
| --- | --- |
| `me()`, `profile()`, `listings()` | Read membership, profile or listings. |
| `requests()`, `request($id)`, `responses()` | Read requests and responses. |
| `drives()`, `offers()`, `orders()` | Read the corresponding collection. |
| `draft($file, $confirm = false)` | Preview or save a private draft. |
| `submit($id, $updatedAt, $confirm = false)` | Preview or submit a draft using the exact `updated_at` from `listings()`. |
| `respond($id, $file, $confirm = false)` | Preview or send a response. |
| `logout()` | Immediately revoke the shared CLI session and clear its credential. |

Only boolean `true` confirms, even when strict typing is disabled. Use regular
JSON files up to 16 KiB. Arguments starting with `-` are rejected; use
`./-name.json` for such a filename. Catch `Ipto\Network\NetworkException` for
CLI and JSON errors. Diagnostics are truncated. Check the current state before
retrying a write.

Run `php tests/client.php` on macOS or Linux for offline tests.
