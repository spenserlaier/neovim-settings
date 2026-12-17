"""tmux-jump: Quick Jump (Ctrl-a Space) and per-window colors.

Quick Jump shows a letter under each of the first sixteen windows, on a third
status row, and switches to the window whose letter (or index digit) you press.

How it works:
  1. `start` records the letters in session options and switches the client to
     the `window-jump` key table, where every letter and digit is bound to
     `key` (see `bind`). The third status row (tmux/common.conf) reads those
     options to draw the letters.
  2. Pressing a key runs `key`, which looks the letter up and selects the
     window. Esc and any other key run `cancel`; `o` opens the window picker.
  3. Either way, `finish` removes the options and restores the status bar.

tmux can also leave the key table on its own (a mouse click, a session switch,
a detach), so `start` launches `watch`, which waits for that and cleans up, and
tmux hooks run `cleanup` for jumps whose client went away. Each jump gets a
token so that cleanup of an old jump can never undo a newer one.

Usage:
  tmux-jump start SESSION CLIENT
  tmux-jump key KEY SESSION CLIENT TOKEN TARGETS
  tmux-jump cancel|picker SESSION CLIENT TOKEN
  tmux-jump watch SESSION CLIENT TOKEN
  tmux-jump cleanup
  tmux-jump bind      define the window-jump key table (run by tmux/common.conf)
  tmux-jump colors    give every window its accent color (run by tmux hooks)
"""

from __future__ import annotations

import os
import re
import sys
import time
from collections import Counter

from tmuxlib import lines, option, self_command, tmux

LETTERS = "asdfghjklzxcvbnm"  # home row first; one per window, in order
DIGITS = "0123456789"  # window indexes 0-9 also work while jumping

# Window colors (Catppuccin Mocha). A window keeps its color for its lifetime.
PALETTE = ["#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#cba6f7", "#fab387", "#94e2d5", "#f5c2e7"]

# Session options used while a jump is active.
JUMP_OPTIONS = ["@jump_targets", "@jump_command_windows", "@jump_previous_status",
                "@jump_client", "@jump_token"]


# --- Starting a jump -----------------------------------------------------------

def start(session: str, client: str) -> None:
    clear_abandoned_jump(session)

    # A window's "identity" is its name plus directory. When two windows share
    # one, their labels also show the last command run there, to tell them apart.
    # Quoting keeps the fields intact, including newlines in directory names.
    rows = lines("list-windows", "-t", session, "-F",
                 "#{window_id}\t#{window_index}\t"
                 "#{q:window_name} #{s!\n!\\\\n!:#{q:pane_current_path}}")
    windows = [row.split("\t", 2) for row in rows]
    if not windows:
        return
    identity_count = Counter(identity for _, _, identity in windows)

    # Targets are "window/key" pairs, e.g. "@12/a @12/0"; tmux formats and
    # `key` search this string. Digits refer to window indexes 0-9.
    targets = [f"{window}/{index}" for window, index, _ in windows if index in DIGITS]
    targets += [f"{window}/{letter}" for (window, _, _), letter in zip(windows, LETTERS)]
    show_commands = [window for (window, _, identity), _ in zip(windows, LETTERS)
                     if identity_count[identity] > 1]

    previous_status = option(session, "status") or "inherit"
    token = str(os.getpid())
    watcher = self_command(__file__, "watch", session, client, token)

    # One command queue, so the jump is claimed and entered atomically. `-o`
    # fails if another jump already owns the session, which stops the queue.
    claimed = tmux(
        "set-option", "-o", "-t", session, "@jump_client", client, ";",
        "set-option", "-t", session, "@jump_token", token, ";",
        "set-option", "-t", session, "@jump_previous_status", previous_status, ";",
        "set-option", "-t", session, "@jump_targets", f" {' '.join(targets)} ", ";",
        "set-option", "-t", session, "@jump_command_windows", f" {' '.join(show_commands)} ", ";",
        "switch-client", "-c", client, "-T", "window-jump", ";",
        "set-option", "-t", session, "status", "3", ";",
        "run-shell", "-b", watcher, ";",
        "display-message", "-p", "claimed",
    )
    if claimed != "claimed":
        clear_abandoned_jump(session)


# --- Keys pressed during a jump ------------------------------------------------

def press(key: str, session: str, client: str, token: str, targets: str) -> None:
    if not token.isdigit():
        return  # no jump is active
    finish(session, token)
    match = re.search(rf" (@[0-9]+)/{re.escape(key)} ", targets)
    if match:
        tmux("select-window", "-t", f"{session}:{match[1]}")


def open_picker(session: str, client: str, token: str) -> None:
    if not token.isdigit():
        return
    finish(session, token)
    tmux("display-popup", "-c", client, "-t", f"{session}:", "-E", "-w", "90%", "-h", "90%",
         "tmux-pick windows")


def cancel(session: str, client: str, token: str) -> None:
    if token.isdigit():
        finish(session, token)


# --- Ending a jump -------------------------------------------------------------

def finish(session: str, token: str) -> None:
    """Remove the jump's options and restore the status bar height."""
    previous = option(session, "@jump_previous_status")
    restore = ""
    if previous == "inherit":
        restore = f"set-option -u -t '{session}' status ; "
    elif previous in ("off", "on", "2", "3", "4", "5"):
        restore = f"set-option -t '{session}' status {previous} ; "
    unset = " ; ".join(f"set-option -qu -t '{session}' {name}" for name in JUMP_OPTIONS)
    # Only if this is still the active jump: a late cleanup must never tear
    # down a newer one.
    tmux("if-shell", "-F", "-t", f"{session}:", f"#{{==:#{{@jump_token}},{token}}}", restore + unset)


def clear_abandoned_jump(session: str) -> None:
    """Finish a jump whose client has left the window-jump key table."""
    owner = option(session, "@jump_client")
    if not owner:
        return
    jumping_clients = lines("list-clients", "-t", session, "-F",
                            "#{?#{==:#{client_key_table},window-jump},#{client_name},}")
    if owner not in jumping_clients:
        finish(session, option(session, "@jump_token"))


def watch(session: str, client: str, token: str) -> None:
    """Wait until the client leaves this jump, however that happens, then clean up."""
    still_jumping = f"{client} window-jump {token}"
    while still_jumping in lines("list-clients", "-t", session, "-F",
                                 "#{client_name} #{client_key_table} #{@jump_token}"):
        time.sleep(0.25)
    time.sleep(0.1)  # let a key binding that is already queued read the targets first
    finish(session, token)


def cleanup() -> None:
    for session in lines("list-sessions", "-f", "#{@jump_client}", "-F", "#{session_id}"):
        clear_abandoned_jump(session)


# --- Setup ---------------------------------------------------------------------

def bind() -> None:
    """Bind every letter and digit in the window-jump key table to `key`."""
    commands = []
    for key in LETTERS + DIGITS:
        command = (f"tmux-jump key {key} #{{q:session_id}} #{{q:client_name}} "
                   "#{q:@jump_token} #{q:@jump_targets}")
        commands += ["bind-key", "-T", "window-jump", key, "run-shell", command, ";"]
    tmux(*commands[:-1])


def colors() -> None:
    """Give each window a color from its id, so neighbors differ and it never changes."""
    commands = []
    for window in sorted(set(lines("list-windows", "-a", "-F", "#{window_id}"))):
        accent = PALETTE[int(window[1:]) % len(PALETTE)]
        commands += ["set-option", "-w", "-t", window, "@window_accent", accent, ";",
                     "set-option", "-w", "-t", window, "pane-active-border-style", f"fg={accent}", ";"]
    if commands:
        tmux(*commands[:-1])


def main(args: list[str]) -> int:
    command, rest = (args[0], args[1:]) if args else ("", [])
    # Key bindings pass the jump's token and targets, which are empty (and so
    # dropped by the shell) when no jump is active: pad missing ones with "".
    padded = rest + ["", "", "", "", ""]
    if command == "start" and len(rest) == 2:
        start(*rest)
    elif command == "key" and len(rest) >= 3:
        press(*padded[:5])
    elif command == "picker" and len(rest) >= 2:
        open_picker(*padded[:3])
    elif command == "cancel" and len(rest) >= 2:
        cancel(*padded[:3])
    elif command == "watch" and len(rest) == 3:
        watch(*rest)
    elif command == "cleanup":
        cleanup()
    elif command == "bind":
        bind()
    elif command == "colors":
        colors()
    else:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
