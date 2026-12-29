"""Synchronous bindings for the installed ipto-network executable."""

import json
import os
import subprocess
from typing import Any

__all__ = ["Client", "NetworkError"]


class NetworkError(RuntimeError):
    """The CLI failed to start, exited unsuccessfully, or returned invalid JSON."""


def _value(value: str) -> str:
    if not isinstance(value, str) or not value or value.startswith("-") or "\0" in value:
        raise ValueError("Expected a nonempty argument without NUL or a leading dash")
    return value


def _run(*args: str, confirm: bool = False) -> Any:
    if type(confirm) is not bool:
        raise TypeError("confirm must be a boolean")
    command = ["ipto-network", *args]
    if confirm:
        command.append("--confirm")
    try:
        result = subprocess.run(command, stdin=subprocess.DEVNULL, capture_output=True)
    except OSError:
        raise NetworkError("Cannot start ipto-network; check your PATH") from None
    if result.returncode:
        detail = result.stderr[:1024].decode("utf-8", errors="replace").strip()
        raise NetworkError(f"ipto-network exited with {result.returncode}: {detail}")
    try:
        return json.loads(result.stdout.decode("utf-8"))
    except ValueError:
        raise NetworkError("Invalid JSON from ipto-network") from None


class Client:
    """Use the current CLI session. Run `ipto-network login` separately."""

    def me(self) -> Any:
        return _run("me")

    def profile(self) -> Any:
        return _run("profile")

    def listings(self) -> Any:
        return _run("listings")

    def requests(self) -> Any:
        return _run("requests")

    def request(self, id: str) -> Any:
        return _run("request", _value(id))

    def responses(self) -> Any:
        return _run("responses")

    def drives(self) -> Any:
        return _run("drives")

    def offers(self) -> Any:
        return _run("offers")

    def orders(self) -> Any:
        return _run("orders")

    def draft(self, file: str | os.PathLike[str], confirm: bool = False) -> Any:
        return _run("draft", _value(os.fspath(file)), confirm=confirm)

    def submit(self, id: str, updated_at: str, confirm: bool = False) -> Any:
        return _run("submit", _value(id), "--updated-at", _value(updated_at), confirm=confirm)

    def respond(self, id: str, file: str | os.PathLike[str], confirm: bool = False) -> Any:
        return _run("respond", _value(id), _value(os.fspath(file)), confirm=confirm)

    def logout(self) -> Any:
        """Revoke the CLI session and clear its stored credential."""
        return _run("logout")
