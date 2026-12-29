# Install the ipto-network CLI and MCP server

One executable provides the CLI and `ipto-network mcp`. Both installers use
[`ipto-ai/ipto-network`](https://github.com/ipto-ai/ipto-network/releases/tag/v0.1.0)
for binaries and source, even when run from an SDK checkout. The default tag is
`v0.1.0`. These commands require that tag and its release assets to be published.

## Install a release

Download the script, review it, then run it as your regular user. If you already
have the script in a trusted checkout, skip the download. The installer replaces
the executable in your chosen directory. It leaves PATH and shell profiles alone.

**macOS (Apple silicon or Intel) or Linux (x86-64 with glibc)**:

```sh
curl -fsSL --proto '=https' --proto-redir '=https' -o install.sh https://raw.githubusercontent.com/ipto-ai/ipto-network/v0.1.0/install.sh
cat install.sh
sh install.sh
"$HOME/.local/bin/ipto-network" --help
```

**Windows x64** (PowerShell with `curl.exe`):

```powershell
curl.exe -fsSL --proto '=https' --proto-redir '=https' -o install.ps1 https://raw.githubusercontent.com/ipto-ai/ipto-network/v0.1.0/install.ps1
Get-Content .\install.ps1
.\install.ps1
& "$HOME\.local\bin\ipto-network.exe" --help
```

For an MCP client, set the command to the **absolute path** of the installed
executable and supply `["mcp"]` as its arguments. Expand `$HOME` yourself if
the client does not expand shell variables.

| Unix | PowerShell | Behavior |
| --- | --- | --- |
| `--version v0.1.0` | `-Version v0.1.0` | Select a `vX.Y.Z` tag. |
| `--bin-dir "$HOME/bin"` | `-BinDir "$HOME\bin"` | Choose a writable directory. Default: `.local/bin` under your home directory. |
| `--source` | `-Source` | Build the tagged source with Cargo, skipping binary downloads. |
| `--fallback-to-source` | `-FallbackToSource` | Allow a build only for an unsupported architecture/platform or HTTP 404 on the binary. |

The installer downloads the raw `ipto-network-<Rust target>` file (`.exe` on
Windows) and verifies its SHA-256 against `SHA256SUMS` from the same release
before installing. Unix needs `sha256sum` or `shasum`; Windows uses `Get-FileHash`.
Missing checksums, mismatches, and transport errors stop installation, even
with fallback enabled. Checksums detect corruption; anyone able to replace both
release files could also change the checksum. Only use releases you trust.

## Build from source

Install stable Rust with Cargo and your platform's build tools. Builds can run
code from the project and its dependencies. Use `sh install.sh --source` or
`.\install.ps1 -Source` to keep the installer destination. For musl Linux,
choose source explicitly because the x86-64 release targets glibc.

To use Cargo's own install directory (usually `~/.cargo/bin`), run:

```sh
cargo install --git https://github.com/ipto-ai/ipto-network --locked --tag v0.1.0 --bin ipto-network ipto-network
```

From a local **ipto-network CLI checkout**, including before the first release:

```sh
cargo install --locked --path . --bin ipto-network
```

For a local build without installation, run `cargo build --locked --release --bin ipto-network`
and use `target/release/ipto-network` (`.exe` on Windows).

## Test the installers

Run `sh tests/install.sh` on Unix or `.\tests\install.ps1` on Windows.
These tests replace download and Cargo commands with local fixtures and use
temporary install directories. They require no GitHub release or network access.
