# tmux

Configured in `tmux/common.conf`. The prefix is **Ctrl-a**.

The helper programs are Python, in `tmux/scripts/`; each file starts with an
explanation of how it works:

| File | Command | Does |
| --- | --- | --- |
| `pick.py` | `tmux-pick` | Session, window, and directory pickers |
| `jump.py` | `tmux-jump` | Quick Jump and window colors |
| `task_indicator.py` | `~/.config/tmux/task-indicator` | Status markers for agents and window visits |
| `codex_status.py` | `~/.config/tmux/codex-status` | Reads Codex's status reports |

`fish/tmux-status.fish` reports shell commands to the status bar. It calls tmux
directly rather than a helper, because it runs around every command you type.
`scripts/test-tmux.py` tests all of it against a separate tmux server.

Run `cheat-sheet tmux` for the annotated shortcuts, or see
[INSTALLED.md](../INSTALLED.md#shortcuts).

## Quick reference

| Keys | Action |
| --- | --- |
| Ctrl-h/j/k/l | Move between panes (and Neovim splits) |
| Ctrl-a v / s | Split side by side / top and bottom |
| Ctrl-a H/J/K/L | Resize the pane (repeatable) |
| Ctrl-a f | Find a session |
| Ctrl-a F | Pick a directory and open or create its session |
| Ctrl-a g | Pick a window in this session |
| Ctrl-a Space | Quick Jump to a window |
| Ctrl-a n / p | Next / previous window (repeatable) |
| Ctrl-a l | Last window |
| Ctrl-a Left / Right | Move the window left / right (repeatable) |
| Ctrl-a , | Rename the window |
| Ctrl-a r | Reload the configuration |

Ctrl-a f and Ctrl-a F also work from a Fish prompt outside tmux.

## Sessions

**Ctrl-a f** lists all sessions, including detached ones, with their directory,
window count, and whether they're attached. Sessions with numeric names are shown
with their directory's name, e.g. `neovim-settings (session 10)`, and the status
bar hides numeric names.

To delete a session from the picker: Esc for normal mode, then `dd`. The
confirmation names the session and warns that its processes will end; only `y`
confirms. Deleting the current session switches to another one first.

**Ctrl-a F** picks a directory and opens a session named after it, creating it
if needed.

Both pickers show a large, colored preview of the selected session's or
window's active pane (a snapshot, not live). Ctrl-/ toggles it.

## Quick Jump

**Ctrl-a Space** shows a letter under each of the first sixteen windows. Press a
letter or a window number (`0`–`9`) to jump; Esc cancels; `o` opens the full
window picker.

When windows share a name and directory, their labels add the last command run
in them (e.g. `git diff`) so you can tell them apart.

## Status bar

Each window gets a stable color, also used in the picker and on the active pane
border. Colors repeat after eight windows.

The marker before each window name shows what is happening in it:

| Marker | Meaning |
| --- | --- |
| `●` | Idle |
| `◐` | Working |
| `?` | An agent is waiting for input |
| `✓` | Finished (stays until you visit the window) |
| `!` | Failed |

Fish reports foreground commands (`fish/tmux-status.fish`). Claude Code and
Codex report their own turns, through `tmux/scripts/task_indicator.py`:

- Claude Code through hooks that Home Manager merges into
  `~/.claude/settings.json` on activation (view them with `/hooks`). Other
  settings in that file are left alone.
- Codex through the `codex` Fish wrapper, which reads Codex's status output from
  its pane.

Shells or Codex sessions started before an update need restarting (`exec fish`)
to report.

## Shell

New windows and panes always run the managed Fish, whatever the login shell is.
Sessions are saved and restored by the Resurrect and Continuum plugins.
