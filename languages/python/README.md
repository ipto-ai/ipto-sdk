# IPTO Network for Python

Requires Python 3.10+ and `ipto-network` on `PATH`. From this directory, install
with `python -m pip install .`. Run `ipto-network login` interactively in your
terminal before using the client. The CLI manages credentials and inherits
`IPTO_NETWORK_ENV` from your process.

```python
from pathlib import Path
from ipto_network import Client

client = Client()
print(client.requests())
file = Path("listing.json")
print(client.draft(file))  # Local preview
# After reviewing the preview:
# client.draft(file, confirm=True)
```

Each synchronous call launches the CLI directly and returns decoded JSON.

| Methods | Behavior |
| --- | --- |
| `me()`, `profile()`, `listings()` | Read membership, profile or listings. |
| `requests()`, `request(id)`, `responses()` | Read requests and responses. |
| `drives()`, `offers()`, `orders()` | Read the corresponding collection. |
| `draft(file, confirm=False)` | Preview or save a private draft. |
| `submit(id, updated_at, confirm=False)` | Preview or submit a draft using the exact `updated_at` from `listings()`. |
| `respond(id, file, confirm=False)` | Preview or send a response. |
| `logout()` | Immediately revoke the shared CLI session and clear its credential. |

Only boolean `True` confirms. Use regular JSON files up to 16 KiB. Arguments
starting with `-` are rejected; use `./-name.json` for such a filename.
Catch `ipto_network.NetworkError` for startup, exit or JSON errors. CLI
diagnostics are truncated. Check the current state before retrying a write.

Run offline tests with `python -m unittest discover -s tests`.
