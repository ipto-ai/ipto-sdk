<p align="center">
  <img src="docs/images/header.svg" width="100%" alt="IPTO SDK — Rust, language bindings and OpenAPI">
</p>

<p align="center">
  <a href="https://github.com/ipto-ai/ipto-sdk/actions/workflows/check.yml"><img alt="SDK checks" src="https://github.com/ipto-ai/ipto-sdk/actions/workflows/check.yml/badge.svg"></a>
  <a href="api/openapi.json"><img alt="OpenAPI 3.1" src="https://img.shields.io/badge/OpenAPI-3.1-6651db"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-63dbc5"></a>
</p>

<p align="center">
  <a href="#try-it-in-two-minutes">Quickstart</a> · <a href="#language-support">Languages</a> · <a href="api/README.md">HTTP API</a> · <a href="https://github.com/ipto-ai/ipto-network">CLI, MCP &amp; skills</a> · <a href="https://network.ipto.ai">Supplier access</a>
</p>

**Connect your application to the IPTO data marketplace.** Help suppliers discover requests that fit their datasets, services or RL environments. Preview exactly what will leave the device, submit reviewed metadata and track responses through to orders.

> **Developer preview · v0.1.0.** Offline examples and integration tests work without an account. Connected operations depend on the supplier API rollout. Businesses and individual contributors can [request an invitation](https://network.ipto.ai).

## Try it in two minutes

From a checkout with stable Rust installed:

```sh
git clone https://github.com/ipto-ai/ipto-sdk.git
cd ipto-sdk
cargo run --locked --example preview
```

![Rust preview of metadata for 100 fictional invoice records. The example does not send anything.](docs/images/preview.svg)

The [example](examples/preview.rs) creates a listing preview in memory. It never opens a dataset or calls the marketplace. For a second offline example, run `node api/check.mjs` with Node 20+ to exercise a simulated device login and check the API examples.

## Choose an integration

Connecting a trusted assistant without a local executable? See the [hosted MCP setup](https://github.com/ipto-ai/ipto-network/blob/main/docs/mcp.md) for read-only supplier access after rollout.

![Applications connect through native Rust or local CLI bindings. A supplier reviews metadata before sending it to IPTO.](docs/images/connection.svg)

| Your system | Start here |
| --- | --- |
| Desktop application or Rust service with an interactive operator | [Native Rust client](#native-rust) |
| Python workflow, Node backend or another local tool | [Language bindings](#language-support) using one installed executable |
| A separate application with its own device session | [OpenAPI 3.1 contract](api/openapi.json) and [HTTP walkthrough](api/README.md) |
| Terminal, agent or MCP host | [IPTO Network](https://github.com/ipto-ai/ipto-network) |

### Install the CLI and MCP server

The included installers fetch the [IPTO Network executable](https://github.com/ipto-ai/ipto-network/releases), including the MCP server and agent skills. Review the script before running it. The language bindings require this executable on `PATH`.

```sh
# macOS or Linux, from this repository
sh install.sh --fallback-to-source
export PATH="$HOME/.local/bin:$PATH"
ipto-network --help
```

```powershell
# Windows PowerShell
.\install.ps1 -FallbackToSource
$env:Path = "$HOME\.local\bin;$env:Path"
ipto-network --help
```

See [Cargo, checksum verification and custom directories](docs/install.md). Run `ipto-network login` in your terminal before connected calls. Each application must run as the OS user who authorized the CLI. The SDK does not sign in automatically.

## Language support

The native Rust implementation talks to the API. The other bindings run `ipto-network` locally and use its JSON output. They target environments where a process can launch a trusted executable. For browser and mobile integrations, use an application backend and the [device-flow guide](api/README.md).

| Ecosystem | Source and examples |
| --- | --- |
| Native | [Rust](src/lib.rs) · [Examples](examples) |
| JavaScript and data tools | [JavaScript and TypeScript](languages/javascript) · [Python](languages/python) · [PowerShell](languages/powershell) |
| JVM and .NET | [Java](languages/java) · [Kotlin](languages/kotlin) · [C#](languages/csharp) |
| Services and applications | [Go](languages/go) · [Swift](languages/swift) · [Dart](languages/dart) |
| Web and scripting | [PHP](languages/php) · [Ruby](languages/ruby) · [Elixir](languages/elixir) |

Install bindings from the linked source directories. For additional languages such as C++, Scala and C, see [client generation](api/README.md). Generated clients need their own authentication and storage integration.

### Python

```sh
python -m pip install ./languages/python
```

```python
from ipto_network import Client

client = Client()
for request in client.requests():
    if not request["responded"]:
        print(request["ref"], request["fit"], request["closes_on"])
```

### JavaScript and TypeScript

```sh
npm install ./languages/javascript
```

```js
import { Client } from "@ipto-ai/network";

const client = new Client();
const matches = await client.requests();
if (Array.isArray(matches)) {
  console.log(matches.filter(item => item && typeof item === "object" && "targeted" in item && item.targeted));
}
```

### Native Rust

```toml
[dependencies]
ipto-sdk = { git = "https://github.com/ipto-ai/ipto-sdk", tag = "v0.1.0" }
serde_json = "1"
tokio = { version = "1", features = ["macros", "rt-multi-thread"] }
```

```rust
use ipto_sdk::Preview;
use serde_json::json;

fn main() -> Result<(), &'static str> {
    let draft = Preview::draft(json!({
        "name": "Fictional invoices", "kind": "dataset", "modality": "tabular"
    }))?;
    println!("{}", draft.payload());
    Ok(())
}
```

Call `draft.confirm().await` only after displaying the target account and payload to the supplier. `ipto_sdk::requests().await` uses the local CLI grant. See the [connected example](examples/matches.rs). Applications that need their own grant can use `network::Login::start("ipto-sdk")` and `poll("ipto-sdk")` with `network::call("ipto-sdk", …)`. Use the same identifier throughout and honor the polling interval.

## From a request to a response

1. **Check the account.** Read `me` for permissions and supported values, then `profile` for coverage and suggestions.
2. **Describe supply.** Preview a draft containing metadata only. After approval, save it privately. Submission for IPTO review is a separate action bound to the draft's `updated_at`.
3. **Read demand.** `requests` returns visible matches and invitations. Use the opaque `id` for a single request. An empty result can mean no current match.
4. **Propose a reply.** Show the exact note, optional listing, price, unit and currency. Send only after explicit confirmation. Check `responses` before retrying a write.
5. **Follow progress.** Read `drives`, `offers` and `orders`. The supplier website handles contracts, delivery and updates to existing responses.

## Privacy and access

- The device flow uses the system browser. Only approve codes you generated yourself. Sign out with `ipto-network logout` or revoke a device under **Account → Connected apps**.
- Keep credentials out of source, screenshots and model context. Prefer the local credential store and an isolated OS account for each operator. Never share one CLI login across unrelated customers.
- Files are outside the listing API. Review free text for private information. A listing, match or reply grants no permission to train on or redistribute a dataset.
- `IPTO_NETWORK_ENV` defaults to production. `local`, `test` and `next-test` use separate credential entries. Use synthetic data for testing.

[Open an issue](https://github.com/ipto-ai/ipto-sdk/issues) · [Discuss an integration](https://github.com/orgs/ipto-ai/discussions) · [MIT license](LICENSE)
