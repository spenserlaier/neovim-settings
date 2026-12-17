"""Helpers shared by the tmux scripts in this directory."""

from __future__ import annotations

import os
import shlex
import subprocess
import sys


def tmux(*args: str) -> str:
    """Run a tmux command and return its output without the trailing newline.

    Several commands can be chained in one call with a ";" argument, which tmux
    runs as a single queue (as `\\;` would on a command line). Errors are
    ignored: callers check the output instead.
    """
    result = subprocess.run(["tmux", *args], stdout=subprocess.PIPE,
                            stderr=subprocess.DEVNULL, text=True, check=False)
    return result.stdout.rstrip("\n")


def tmux_ok(*args: str) -> bool:
    """Run a tmux command and report whether it succeeded."""
    return subprocess.run(["tmux", *args], stdout=subprocess.DEVNULL,
                          stderr=subprocess.DEVNULL, check=False).returncode == 0


def lines(*args: str) -> list[str]:
    """Run a tmux command and split its output into lines."""
    output = tmux(*args)
    return output.split("\n") if output else []


def option(target: str, name: str) -> str:
    """The value of a session option, or "" when it isn't set."""
    return tmux("show-options", "-qv", "-t", target, name)


def inside_tmux() -> bool:
    return bool(os.environ.get("TMUX"))


def go_to_session(target: str) -> int:
    """Switch this client to a session, or attach to it from outside tmux."""
    command = "switch-client" if inside_tmux() else "attach-session"
    return subprocess.run(["tmux", command, "-t", target], check=False).returncode


def self_command(script: str, *args: str) -> str:
    """A shell command that runs one of these scripts again, e.g. for fzf previews.

    `script` is the caller's __file__. Using the same interpreter and an absolute
    path keeps it working wherever tmux or fzf runs it.
    """
    # -S: these scripts need only the standard library; skipping site setup
    # saves about 10 ms per run.
    return shlex.join([sys.executable, "-S", os.path.abspath(script), *args])


def colored(text: str, hex_color: str) -> str:
    """Wrap text in a 24-bit terminal color, given as "#rrggbb"."""
    red, green, blue = (int(hex_color[i:i + 2], 16) for i in (1, 3, 5))
    return f"\x1b[38;2;{red};{green};{blue}m{text}\x1b[0m"
