# IPTO Network for Ruby

Requires Ruby 3.1+ and `ipto-network` on `PATH`. Add this directory to your
Gemfile and run `bundle install`:

```ruby
gem "ipto-network", path: "/path/to/ipto-sdk/languages/ruby"
```

Run `ipto-network login` interactively in your terminal. The CLI manages
credentials and inherits `IPTO_NETWORK_ENV` from your process.

```ruby
require "ipto_network"

client = IptoNetwork::Client.new
p client.requests
p client.draft("listing.json") # Local preview
# After reviewing the preview:
# client.draft("listing.json", confirm: true)
```

Each call launches the CLI directly and returns parsed JSON with string keys.

| Methods | Behavior |
| --- | --- |
| `me`, `profile`, `listings` | Read membership, profile or listings. |
| `requests`, `request(id)`, `responses` | Read requests and responses. |
| `drives`, `offers`, `orders` | Read the corresponding collection. |
| `draft(file, confirm: false)` | Preview or save a private draft. |
| `submit(id, updated_at, confirm: false)` | Preview or submit a draft using the exact `updated_at` from `listings`. |
| `respond(id, file, confirm: false)` | Preview or send a response. |
| `logout` | Immediately revoke the shared CLI session and clear its credential. |

Only boolean `true` confirms. Use regular JSON files up to 16 KiB. Arguments
starting with `-` are rejected; use `./-name.json` for such a filename.
Rescue `IptoNetwork::Error` for CLI and JSON errors. Diagnostics are truncated.
Check the current state before retrying a write.

Run `ruby test/client_test.rb` with Minitest installed on macOS or Linux
for offline tests.
