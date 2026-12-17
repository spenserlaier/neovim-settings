"""Status bar markers for agents (Claude Code, Codex) and window visits.

Installed as ~/.config/tmux/task-indicator, a fixed path that Claude Code's
hooks call (home/tmux.nix merges them into ~/.claude/settings.json).

Each pane has two tmux options that the status bar turns into a marker
(see @status_task_icon in tmux/common.conf):

  @task_state   set by Fish around shell commands (fish/tmux-status.fish)
  @agent_state  set here, for an agent running in the pane

  idle ●   working ◐   waiting ? (needs your input)   done ✓   failed !

"done" and "failed" stay until you look at the window: `visit` (run by tmux
hooks when a window becomes visible) clears them. A result that arrives while
you are already looking at the window shows as idle straight away.

Usage:
  task-indicator agent-start|agent-working|agent-waiting|agent-idle   (in a pane)
  task-indicator agent-done|agent-failed|agent-exit                   (in a pane)
  task-indicator visit WINDOW
"""

from __future__ import annotations

import os
import sys

from tmuxlib import lines, tmux


def set_agent_state(pane: str, state: str) -> None:
    tmux("set-option", "-qp", "-t", pane, "@agent_state", state)


def report_result(pane: str, state: str) -> None:
    """Set done/failed, or idle if someone is already viewing the window."""
    tmux("if-shell", "-F", "-t", pane, "#{window_active_clients}",
         f"set-option -qp -t {pane} @agent_state idle",
         f"set-option -qp -t {pane} @agent_state {state}")


def report(action: str, pane: str) -> None:
    """Apply an agent event to a pane."""
    if action == "agent-start":
        set_agent_state(pane, "working")
    elif action == "agent-working":
        # A tool finished. Only matters if we showed "waiting" before it.
        tmux("if-shell", "-F", "-t", pane, "#{==:#{@agent_state},waiting}",
             f"set-option -qp -t {pane} @agent_state working")
    elif action == "agent-waiting":
        set_agent_state(pane, "waiting")
    elif action == "agent-idle":
        set_agent_state(pane, "idle")
    elif action == "agent-done":
        report_result(pane, "done")
    elif action == "agent-failed":
        report_result(pane, "failed")
    elif action == "agent-exit":
        tmux("set-option", "-qup", "-t", pane, "@task_state", ";",
             "set-option", "-qup", "-t", pane, "@agent_state")


def visit(window: str) -> None:
    """Acknowledge finished results in a window that someone is now viewing."""
    if tmux("display-message", "-p", "-t", window, "#{window_active_clients}") in ("", "0"):
        return
    commands = []
    for pane in lines("list-panes", "-t", window, "-F", "#{pane_id}"):
        commands += [
            "if-shell", "-F", "-t", pane, "#{m/r:^(done|failed)$,#{@agent_state}}",
            f"set-option -qp -t {pane} @agent_state idle", ";",
            "if-shell", "-F", "-t", pane, "#{m/r:^(done|failed)$,#{@task_state}}",
            f"set-option -qup -t {pane} @task_state", ";",
        ]
    if commands:
        tmux(*commands[:-1])


def main(args: list[str]) -> int:
    if len(args) == 2 and args[0] == "visit":
        visit(args[1])
    elif len(args) == 1 and args[0].startswith("agent-"):
        pane = os.environ.get("TMUX_PANE")
        if os.environ.get("TMUX") and pane:
            report(args[0], pane)
    elif args and args[0] in ("task-start", "task-end"):
        pass  # Fish shells started before fish/tmux-status.fish; `exec fish` updates them
    else:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
