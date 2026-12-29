# IPTO Network for PowerShell

Requires Windows PowerShell 5.1 or PowerShell 7+ and `ipto-network` on `PATH`.
Run `ipto-network login` interactively. The CLI manages credentials and
inherits `IPTO_NETWORK_ENV`. From this directory:

```powershell
Import-Module .\IptoNetwork.psd1
$client = New-IptoNetworkClient
$client.Requests()
$client.Draft('listing.json')        # Local preview
# $client.Draft('listing.json', $true)  # Save after review
```

Read with `Me()`, `Profile()`, `Listings()`, `Requests()`, `Request($id)`,
`Responses()`, `Drives()`, `Offers()` and `Orders()`. Calls return decoded
JSON and throw on CLI or JSON errors. Check state before retrying a write.

`Draft($file)`, `Submit($id, $updatedAt)` and `Respond($id, $file)` preview
locally. Only a final boolean `$true` saves, submits or sends. Use the exact
`updated_at` from listings and regular JSON files up to 16 KiB. Prefix filenames
starting with `-` with `./`. `Logout()` immediately revokes the shared session.

Run `.\tests\Client.Tests.ps1` on Windows with the .NET Framework C# compiler.
It builds a temporary offline fake and needs no login or Pester installation.
