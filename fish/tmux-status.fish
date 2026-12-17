# Report shell commands to the tmux status bar (docs/tmux.md#status-bar).
#
# Fish runs these before and after every command you enter, and waits for
# them, so each makes a single tmux call and starts no other program. Agents
# report through ~/.config/tmux/task-indicator instead (tmux/scripts/).
#
# Pane options set here:
#   @task_state          working, then done/failed (or idle if you're watching)
#   @last_shell_command  "git diff", "ls", ...: Quick Jump uses it to tell
#                        apart windows with the same name and directory

function __tmux_in_pane --description 'True inside a tmux pane, outside private mode'
    set -q TMUX[1] TMUX_PANE[1]; and test -n "$TMUX_PANE"; and not set -q fish_private_mode
end

function __tmux_foreground_command --argument-names line
    # A trailing & (not escaped by an odd number of backslashes) runs it in the background.
    not string match -qr '(^|[^\\\\])(?:\\\\\\\\)*&\s*$' -- "$line"
end

function __tmux_command_label --argument-names line --description 'Command name, plus a known subcommand'
    # Tokenize without evaluating the command; keep only names and subcommands.
    set -l words
    printf '%s\n' "$line" | read --tokenize --array words
    while contains -- "$words[1]" command builtin exec time env sudo
        set -e words[1]
    end
    if string match -q '*=*' -- "$words[1]"
        return 1
    end
    set -l program (string replace -r '^.*/' '' -- "$words[1]")
    if not string match -qr '^[a-zA-Z0-9_.][a-zA-Z0-9_.+-]*$' -- "$program"
        return 1
    end
    switch "$program:$words[2]"
        case git:diff git:log git:status git:add git:commit git:push git:pull git:fetch git:switch git:rebase \
            jj:diff jj:log jj:status jj:describe jj:new jj:edit jj:rebase jj:git \
            nix:build nix:develop nix:run nix:flake nix:fmt nix:eval \
            cargo:build cargo:check cargo:run cargo:test \
            npm:run npm:test npm:install pnpm:run pnpm:test pnpm:install \
            uv:run uv:sync uv:pip
            echo "$program $words[2]"
        case '*'
            echo "$program"
    end
end

function __tmux_task_start --on-event fish_preexec
    __tmux_in_pane; and __tmux_foreground_command "$argv[1]"; or return 0
    command tmux set-option -qp -t "$TMUX_PANE" @task_state working 2>/dev/null
end

function __tmux_task_end --on-event fish_postexec
    set -l command_status $status
    __tmux_in_pane; or return 0
    set -l pane "$TMUX_PANE"
    set -l commands

    if __tmux_foreground_command "$argv[1]"
        set -l result done
        test $command_status -ne 0; and set result failed
        # Back at the prompt, any agent that ran here is finished. If someone is
        # viewing this window there is nothing to point out: show idle.
        set -a commands set-option -qup -t $pane @agent_state \; \
            if-shell -F -t $pane '#{window_active_clients}' \
            "set-option -qp -t $pane @task_state idle" \
            "set-option -qp -t $pane @task_state $result" \;
    end

    set -l label (__tmux_command_label "$argv[1]")
    and set -a commands set-option -qp -t $pane @last_shell_command "$label" \;

    if set -q commands[1]
        command tmux $commands[1..-2] 2>/dev/null
    end
end
