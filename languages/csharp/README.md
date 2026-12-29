# IPTO Network for .NET

Use .NET 8+ on Windows, macOS or Linux. Add a project reference to
`src/Ipto.Network.csproj`, put `ipto-network` on PATH and run
`ipto-network login` in a terminal. The client runs the CLI directly with
the inherited `IPTO_NETWORK_ENV`. Credentials stay with the CLI.

```csharp
using Ipto.Network;

var client = new NetworkClient(); // or pass an absolute executable path
Console.WriteLine(await client.RequestsAsync());
Console.WriteLine(await client.DraftAsync("listing.json"));
```

Each method returns `Task<JsonElement>` from JSON stdout. Expect `IOException`
for launch or nonzero exit (with stderr), and `JsonException` for invalid JSON.

Methods: `MeAsync()`, `ProfileAsync()`, `ListingsAsync()`, `RequestsAsync()`,
`RequestAsync(id)`, `ResponsesAsync()`, `DrivesAsync()`, `OffersAsync()`,
`OrdersAsync()` and `LogoutAsync()`. `DraftAsync(file)`, `SubmitAsync(id, updatedAt)`
and `RespondAsync(id, file)` preview locally (`{"sent":false,"path":"…","preview":{…}}`).
Only `confirm: true` adds `--confirm`. Use UUID strings and copy `updated_at`
from `ListingsAsync()`.

Supply regular UTF-8 JSON files up to 16 KiB containing supplier metadata.
Example draft: `{"name":"Example","languages":["en"]}`. Example response:
`{"note":"Available","price":25,"currency":"USD"}`.

Run `dotnet run --project tests` here. The console test uses its own
executable as an offline fake and exits nonzero on failure.
