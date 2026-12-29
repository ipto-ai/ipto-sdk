# IPTO Network for Elixir

Requires Elixir 1.18+, OTP 27+ for native JSON, and `ipto-network` on `PATH`.
Add `{:ipto_network, path: "/path/to/ipto-sdk/languages/elixir"}` to your Mix
dependencies. Run `ipto-network login` interactively. The CLI manages
credentials and inherits `IPTO_NETWORK_ENV`.

```elixir
{:ok, requests} = IptoNetwork.requests()
{:ok, preview} = IptoNetwork.draft("listing.json")
IO.inspect(preview)
# IptoNetwork.draft("listing.json", confirm: true) # Save after review
```

Read with `me()`, `profile()`, `listings()`, `requests()`, `request(id)`,
`responses()`, `drives()`, `offers()` and `orders()`. Calls return
`{:ok, decoded_json}` or `{:error, message}`. Invalid arguments raise
`ArgumentError`. Check state before retrying a write.

`draft(file)`, `submit(id, updated_at)` and `respond(id, file)` preview locally.
Only `confirm: true` saves, submits or sends. Use the exact `updated_at` from
listings and regular JSON files up to 16 KiB. Prefix filenames starting with
`-` with `./`. `logout()` immediately revokes the shared session.

Run `mix test` here for offline tests on macOS or Linux with Python 3
installed for the fake executable.
