#!/usr/bin/env python3
"""fzf with basic vi modes, shared by every picker in this repository.

Usage: vi-fzf [FZF OPTIONS...]   (all arguments are passed on to fzf)

The picker starts in insert mode, where typing filters. Esc switches to normal
mode: j/k move, i or / return to insert mode, and Esc again cancels. The input
line is hidden in normal mode, which keeps the query from being edited by
accident. The border label always shows the current mode.

Set VI_FZF_MODE_FILE to a file path to remember the mode between runs, for
callers that reopen the picker (the nvim picker and jjr).
"""

import os
import sys

INSERT_LABEL = " INSERT · Esc: normal · Ctrl-C: cancel "
NORMAL_LABEL = " NORMAL · j/k: move · i or /: insert · Esc: cancel "

# j, k, i and / are typed as text in insert mode and act as keys in normal mode.
MODE_KEYS = "j,k,i,/"
INSERT_ACTIONS = f"show-input+unbind({MODE_KEYS})+change-border-label({INSERT_LABEL})"
NORMAL_ACTIONS = f"hide-input+rebind({MODE_KEYS})+change-border-label({NORMAL_LABEL})"


def main() -> None:
    insert_actions = INSERT_ACTIONS
    normal_actions = NORMAL_ACTIONS
    start_actions = f"unbind({MODE_KEYS})"

    mode_file = os.environ.get("VI_FZF_MODE_FILE")
    if mode_file:
        insert_actions += '+execute-silent(printf insert > "$VI_FZF_MODE_FILE")'
        normal_actions += '+execute-silent(printf normal > "$VI_FZF_MODE_FILE")'
        try:
            with open(mode_file) as file:
                if file.read() == "normal":
                    start_actions = normal_actions
        except FileNotFoundError:
            pass

    # Esc must decide at the moment it's pressed: in insert mode it switches to
    # normal mode, in normal mode (input hidden) it cancels. fzf's transform
    # action runs a shell snippet to choose, reading the actions from here.
    os.environ["VI_FZF_NORMAL_ACTIONS"] = normal_actions
    escape = 'test "$FZF_INPUT_STATE" != hidden && printf "%s\\n" "$VI_FZF_NORMAL_ACTIONS" || echo abort'

    # Enter is left alone: callers using --expect depend on its output format.
    # "start:+" appends, so callers such as rgi can still reload on start.
    os.execvp("fzf", [
        "fzf", *sys.argv[1:],
        "--border", f"--border-label={INSERT_LABEL}",
        "--bind", "j:down,k:up",
        "--bind", f"i,/:{insert_actions}",
        "--bind", f"esc:transform:{escape}",
        "--bind", "ctrl-u:half-page-up,ctrl-d:half-page-down",
        "--bind", "ctrl-c:abort",
        "--bind", f"start:+{start_actions}",
    ])


if __name__ == "__main__":
    main()
