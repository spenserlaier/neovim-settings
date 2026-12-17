"""tmux-pick: fuzzy pickers for tmux sessions, windows, and project directories.

Usage:
  tmux-pick sessions          pick a session (Esc, then dd, deletes one)
  tmux-pick windows           pick a window in the current session
  tmux-pick directories [DIR] pick a directory and open or create its session

Bound to Ctrl-a f, Ctrl-a g and Ctrl-a F in tmux/common.conf, and to Ctrl-a f
and Ctrl-a F at a Fish prompt. Every picker uses vi-fzf (scripts/vi-fzf.py).

Internal subcommands, run by fzf while a picker is open:
  preview-session ID, preview-window ID
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
import termios
import tty
from pathlib import Path

from tmuxlib import colored, go_to_session, inside_tmux, lines, self_command, tmux, tmux_ok

TAB = "\t"

# Each fzf row is "<tmux id><TAB><text shown>"; fzf displays only the text
# (--with-nth=2..) and prints the whole row, so the id comes back with it.
SESSION_ROW = TAB.join([
    "#{session_id}",
    # Numeric names are tmux's defaults; show the directory name instead.
    "#{?#{m/r:^[0-9]+$,#{session_name}},#{b:session_path} (session #{session_name}),#{session_name}}"
    " | #{pane_current_path} | #{session_windows} windows#{?session_attached, [attached],}",
])
WINDOW_ROW = TAB.join([
    "#{window_id}",
    "#{@window_accent}",
    "#{window_index}: #{window_name} | #{pane_current_command} | #{pane_current_path}"
    "#{?window_active, [current],}",
])

PREVIEW_WINDOW = "right,65%,border-left,<100(down,65%,border-top)"
SESSIONS_HEADER = "Enter: switch · Esc then dd: delete · Ctrl-/: preview"
WINDOWS_HEADER = "Enter: switch window · Ctrl-/: toggle preview"

# Where `tmux-pick directories` looks for projects.
PROJECT_ROOTS = ["~/Documents", "~/Desktop"]
PROJECT_DEPTH = 4


def fzf(rows: list[str], *options: str) -> list[str]:
    """Show rows in vi-fzf and return its output lines (empty when cancelled)."""
    result = subprocess.run(["vi-fzf", *options], input="\n".join(rows) + "\n",
                            stdout=subprocess.PIPE, text=True, check=False)
    return result.stdout.splitlines()


def row_picker_options(prompt: str, header: str, preview: str, query: str) -> list[str]:
    return [
        "--reverse", "--ansi", "--delimiter", TAB, "--with-nth=2..",
        f"--prompt={prompt}", f"--header={header}", f"--query={query}",
        f"--preview={preview}", f"--preview-window={PREVIEW_WINDOW}",
        "--bind=ctrl-/:toggle-preview",
    ]


# --- Sessions ----------------------------------------------------------------

def pick_session() -> int:
    query = ""
    while True:
        rows = lines("list-sessions", "-F", SESSION_ROW)
        if not rows:
            return 0
        output = fzf(rows, *row_picker_options(
            "Session> ", SESSIONS_HEADER, self_command(__file__, "preview-session", "{1}"), query),
            "--print-query", "--with-shell=sh -c", f"--bind=d:transform:{ON_D}")
        # Output is the query, then "delete" if dd was pressed, then the row.
        if len(output) < 2:
            return 0
        query = output[0]
        session = output[-1].split(TAB)[0]
        if len(output) == 3 and output[1] == "delete":
            confirm_and_delete(session)
            continue  # reopen the list, keeping the query
        return go_to_session(session)


# What `d` does in the session picker. fzf runs this on every d, including
# each d typed into the search, so it is a few lines of sh (8 ms) rather than
# a call back into Python (40 ms). It prints the fzf action to perform:
#   insert mode (input shown)     type the letter
#   normal mode, first d          re-set the header: a no-op whose only effect
#                                 is that fzf remembers it as the last action
#   normal mode, d right after    print "delete" and accept the row
# Any other action in between makes the next d a "first d" again.
ON_D = f"""
if test "$FZF_INPUT_STATE" != hidden; then echo "put(d)"
elif test "$FZF_MATCH_COUNT" -gt 0; then
  if test "$FZF_ACTION" = change-header; then echo "print(delete)+accept-non-empty"
  else echo "change-header({SESSIONS_HEADER})"; fi
fi"""


def confirm_and_delete(session: str) -> None:
    description = tmux("display-message", "-p", "-t", f"{session}:",
                       "#{session_name} — #{session_path} (#{session_windows} windows)")
    if not description:
        return  # the session is already gone
    sessions = lines("list-sessions", "-F", "#{session_id}")
    warning = "All running servers, LLM clients, and other processes in this session will terminate."
    if len(sessions) == 1:
        warning += " This is the last session; you will leave tmux."
    print(f"\nKill {description}?\n{warning}")
    answer = read_key("Press y to kill; any other key cancels [y/N]: ")
    print()
    if answer != "y":
        return

    current = tmux("display-message", "-p", "#{session_id}")
    others = [s for s in sessions if s != session]
    if inside_tmux() and current == session and others:
        # Queue both on the server: switching away can close this popup.
        tmux("switch-client", "-t", others[0], ";", "kill-session", "-t", session)
        sys.exit(0)
    tmux("kill-session", "-t", session)


def read_key(prompt: str) -> str:
    """Read a single key press (no Enter needed); "" at end of input."""
    print(prompt, end="", flush=True)
    if not sys.stdin.isatty():
        return sys.stdin.read(1)
    fd = sys.stdin.fileno()
    saved = termios.tcgetattr(fd)
    try:
        tty.setcbreak(fd)
        return os.read(fd, 1).decode(errors="replace")
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, saved)


def preview_session(session: str) -> int:
    """The session's windows, then a preview of its active window."""
    print(tmux("list-windows", "-t", session, "-F",
               "#{?window_active,▶, } #{window_index}: #{window_name} — #{pane_current_command}"))
    print()
    # A trailing colon targets the session's active window and pane.
    return preview_window(f"{session}:")


# --- Windows -----------------------------------------------------------------

def pick_window() -> int:
    # Resolve the session now, so moving through previews can't change it.
    session = tmux("display-message", "-p", "#{session_id}")
    if not session:
        return 1
    rows = []
    for row in lines("list-windows", "-t", session, "-F", WINDOW_ROW):
        window, accent, text = row.split(TAB, 2)
        marker = colored("●", accent) + " " if accent else ""
        rows.append(f"{window}{TAB}{marker}{text}")
    output = fzf(rows, *row_picker_options(
        "Window> ", WINDOWS_HEADER, self_command(__file__, "preview-window", "{1}"), ""))
    if not output:
        return 0
    window = output[-1].split(TAB)[0]
    return subprocess.run(["tmux", "select-window", "-t", window], check=False).returncode


def preview_window(target: str) -> int:
    """A header line with the window's color and location, then its screen."""
    accent = tmux("display-message", "-p", "-t", target, "#{@window_accent}")
    marker = colored("●", accent) + " " if accent else ""
    print(marker + tmux("display-message", "-p", "-t", target,
                        "#{session_name} > #{window_index}: #{window_name} | #{pane_current_command}\n"
                        "#{pane_current_path}"))
    print(flush=True)
    return subprocess.run(["tmux", "capture-pane", "-ep", "-t", target],
                          stderr=subprocess.DEVNULL, check=False).returncode


# --- Directories -------------------------------------------------------------

def pick_directory(directory: str | None) -> int:
    """Open the session for a project directory, creating it if needed."""
    if directory is None:
        roots = [os.path.expanduser(root) for root in PROJECT_ROOTS]
        found = subprocess.run(["fd", ".", *roots, "-t", "d", "-d", str(PROJECT_DEPTH)],
                               stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True,
                               check=False).stdout.splitlines()
        output = fzf(found)
        if not output:
            return 0
        directory = output[-1]

    # tmux session names can't contain "." or ":".
    name = re.sub(r"[.:]", "_", Path(directory).name)
    if not inside_tmux() and not tmux_ok("list-sessions"):
        # No tmux server yet: start one with this session.
        return subprocess.run(["tmux", "new-session", "-s", name, "-c", directory]).returncode
    if not tmux_ok("has-session", f"-t={name}"):
        tmux("new-session", "-d", "-s", name, "-c", directory)
    return go_to_session(name)


def main(args: list[str]) -> int:
    command, rest = (args[0], args[1:]) if args else ("", [])
    if command == "sessions" and not rest:
        return pick_session()
    if command == "windows" and not rest:
        return pick_window()
    if command == "directories" and len(rest) <= 1:
        return pick_directory(rest[0] if rest else None)
    if command == "preview-session" and len(rest) == 1:
        return preview_session(rest[0])
    if command == "preview-window" and len(rest) == 1:
        return preview_window(rest[0])
    print(__doc__.strip(), file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
