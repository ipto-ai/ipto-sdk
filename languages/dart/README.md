# IPTO Network for Dart

Requires Dart 3 with `dart:io` and `ipto-network` on `PATH`. Add this entry
to your app's `pubspec.yaml`:

```yaml
dependencies:
  ipto_network:
    path: /path/to/ipto-sdk/languages/dart
```

Run `dart pub get`, then `ipto-network login` interactively. The CLI manages credentials and
inherits `IPTO_NETWORK_ENV`.

```dart
import 'package:ipto_network/ipto_network.dart';

Future<void> main() async {
  const client = Client();
  print(await client.requests());
  print(await client.draft('listing.json')); // Local preview
  // await client.draft('listing.json', confirm: true); // Save after review
}
```

Read with `me()`, `profile()`, `listings()`, `requests()`, `request(id)`,
`responses()`, `drives()`, `offers()` and `orders()`. Calls return decoded
JSON as `Future<Object?>`. Catch `NetworkException` for CLI or JSON errors.
Check state before retrying a write.

`draft(file)`, `submit(id, updatedAt)` and `respond(id, file)` preview locally.
Only `confirm: true` saves, submits or sends. Use the exact `updated_at` from
listings and regular JSON files up to 16 KiB. Prefix filenames starting with
`-` with `./`. `logout()` immediately revokes the shared session.

Run `dart test/client_test.dart` here for offline tests on macOS or Linux
with Python 3 installed for the fake executable.
