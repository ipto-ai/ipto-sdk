# IPTO Network for Swift

Swift 5.9+ on macOS 12+ or Linux with `/usr/bin/env` and `ipto-network` on PATH.
Add `.package(path: "../ipto-sdk/languages/swift")` to your Swift package and
`.product(name: "IptoNetwork", package: "swift")` to your target dependencies.
Adjust the relative path for your checkout.

Run `ipto-network login` interactively first. The CLI manages credentials.
Calls inherit `IPTO_NETWORK_ENV` and use Foundation `Process` without a shell.

```swift
import Foundation
import IptoNetwork

let client = NetworkClient() // or use executable: "/absolute/path/to/ipto-network"
let preview = try client.draft("listing.json")
print(String(decoding: preview, as: UTF8.self))
```

Methods block and return validated JSON `Data` for `JSONDecoder`. Run them
off the UI thread. Launch errors propagate; `CLIError` reports nonzero exit
with stderr or invalid JSON.

Use `me()`, `profile()`, `listings()`, `requests()`, `request(id)`, `responses()`,
`drives()`, `offers()`, `orders()` and `logout()`. `draft(file)`,
`submit(id, updatedAt: timestamp)` and `respond(id, file: path)` preview locally
(`{"sent":false,"path":"…","preview":{…}}`). Only `confirm: true` adds
`--confirm`. Use UUID strings and copy `updated_at` from `listings()`.

Files are regular UTF-8 JSON files up to 16 KiB containing supplier metadata.
Example draft: `{"name":"Example","languages":["en"]}`. Example response:
`{"note":"Available","price":25,"currency":"USD"}`.

Run `swift test` here with Python 3 installed for the temporary offline CLI.
