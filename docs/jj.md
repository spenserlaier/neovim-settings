# jj (Jujutsu) and the prompt

Settings and aliases are in `jujutsu/.jjconfig.toml`; Git settings are in
`programs.git` in `home/common.nix`. Git's pager is Delta (side by side).

## Quick reference

| Command | What it does |
| --- | --- |
| `jjr` | Review the current change file by file, with diff previews |
| `jjr -H` | Same, hunk by hunk |
| `jj hist` | The current change's ancestors and descendants, unfiltered |
| `jj recent` | The ten most recent bookmarked commits |
| `jj stacks` | Every workspace's working copy, the changes under it, and their bases |

## jjr

`jjr` lists the files (or hunks, with `-H`) changed in the current change, with
a diff preview. It uses the shared picker keys described in
[shell.md](shell.md#pickers), plus:

| Keys | Action |
| --- | --- |
| Enter | Open the diff full-screen in Delta; quit it to come back |
| Ctrl-O | Open the file in Neovim at that change; the list refreshes when you exit |
| Ctrl-G | Switch between files and hunks, keeping the filter |

It only reads; it never stages, restores, or rewrites anything. Deleted, binary,
and symlinked files open as diffs instead of in Neovim. `jjr -h` shows help.

## Workspaces

`jj stacks` shows how workspaces relate: follow the graph down from each
`name@` to see what it builds on. `jj workspace list` shows their directories.

To start a workspace on top of a particular change:

```sh
jj workspace add --name feature -r base-bookmark ../feature
```

## Prompt

Starship (`starship/starship.toml`) uses `jj-starship` for both jj and Git
repositories, so a colocated repository shows one version-control segment.

A second, peach-colored `↗` row lists up to three remote bookmarks near the
working copy (within ten commits), as of the last fetch. The suffix compares
them with the working copy:

| Suffix | Meaning |
| --- | --- |
| none | Same commit |
| `~N` | Remote is N commits behind |
| `↑N` | Remote is N commits ahead |
| `↔↑N↓M` | Diverged: N commits only on the remote, M only locally |
| `!` | Conflicted bookmark |

`JJ_STARSHIP_ANCESTOR_BOOKMARK_DEPTH` and `JJ_STARSHIP_REMOTE_BOOKMARK_LIMIT`
change the search depth and the number shown. The row comes from
`starship/jj-remote-prompt.py`.
