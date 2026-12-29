# IPTO Network for Go

Go 1.21+ on Windows, macOS or Linux with `ipto-network` on PATH. Run
`ipto-network login` interactively first. Each call starts the CLI directly,
inherits `IPTO_NETWORK_ENV`, and leaves credentials in the CLI's OS store.

For local development, require `github.com/ipto-ai/ipto-sdk/languages/go`
at `v0.0.0` and use `replace github.com/ipto-ai/ipto-sdk/languages/go => ../ipto-sdk/languages/go`
in your application's `go.mod` (adjust the relative path).

```go
package main

import (
    "context"
    "fmt"
    "log"
    ipto "github.com/ipto-ai/ipto-sdk/languages/go"
)

func main() {
    client := ipto.Client{} // or set Executable to an absolute CLI path
    ctx := context.Background()
    preview, err := client.Draft(ctx, "listing.json")
    if err != nil { log.Fatal(err) }
    fmt.Println(string(preview))
}
```

All methods take a context first and return `(json.RawMessage, error)`.
Use `json.Unmarshal` for typed results. Startup, cancellation, nonzero exit
(including stderr), and invalid JSON return errors.

`Me`, `Profile`, `Listings`, `Requests`, `Request(ctx, id)`, `Responses`,
`Drives`, `Offers`, `Orders`, and `Logout` map directly to CLI commands.
`Draft(ctx, file)`, `Submit(ctx, id, updatedAt)` and `Respond(ctx, id, file)`
preview locally (`{"sent":false,"path":"…","preview":{…}}`). Only a final
`true` adds `--confirm`. Use UUIDs and copy `updated_at` from `Listings`.

Files are regular UTF-8 JSON objects up to 16 KiB containing supplier metadata.
Example draft: `{"name":"Example","languages":["en"]}`. Example response:
`{"note":"Available","price":25,"currency":"USD"}`. The CLI validates fields.

Run `go test ./...` here. Tests use the test executable as an offline fake.
