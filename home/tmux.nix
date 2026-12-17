# tmux helper scripts (tmux/scripts/, Python) and the Claude Code hooks that
# report agent state to the tmux status bar. tmux itself is configured by
# programs.tmux in common.nix, from tmux/common.conf.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # -S skips site-packages setup (about 10 ms); the scripts use only the
  # standard library. Quick Jump runs one per key press.
  python = "${pkgs.python3}/bin/python3 -S";
  scripts = ../tmux/scripts; # copied to the Nix store as one directory

  # A command on PATH that runs one of the scripts; INSTALLED.md lists it.
  tmuxCommand =
    name: file: description:
    lib.addMetaAttrs {
      inherit description;
      repoCommand = true;
      repoSource = "tmux/scripts/${file}";
    } (pkgs.writeShellScriptBin name ''exec ${python} ${scripts}/${file} "$@"'');

  # Fixed paths for callers outside the shell: Claude Code hooks and Codex.
  indicatorCommand = lib.escapeShellArg "${config.xdg.configHome}/tmux/task-indicator";
  indicator = pkgs.writeShellScript "tmux-task-indicator" ''exec ${python} ${scripts}/task_indicator.py "$@"'';
  codexStatus = pkgs.writeShellScript "tmux-codex-status" ''exec ${python} ${scripts}/codex_status.py "$@"'';

  hook = command: [
    {
      hooks = [
        {
          type = "command";
          inherit command;
          timeout = 3;
        }
      ];
    }
  ];
  claudeHook = action: hook "${indicatorCommand} ${action} >/dev/null 2>&1 || :";
  claudeDefaults = pkgs.writeText "claude-settings-defaults.json" (builtins.toJSON {
    enabledPlugins = {
      "pyright-lsp@claude-plugins-official" = true;
      "typescript-lsp@claude-plugins-official" = true;
    };
    editorMode = "vim";
    hooks = {
      SessionStart = claudeHook "agent-idle";
      UserPromptSubmit = claudeHook "agent-start";
      PreToolUse = map (group: group // { matcher = "AskUserQuestion|ExitPlanMode"; }) (
        claudeHook "agent-waiting"
      );
      PermissionRequest = claudeHook "agent-waiting";
      PostToolUse = claudeHook "agent-working";
      PostToolUseFailure = claudeHook "agent-working";
      Stop = claudeHook "agent-done";
      StopFailure = claudeHook "agent-failed";
      SessionEnd = claudeHook "agent-exit";
    };
  });
in
{
  home.packages = [
    (tmuxCommand "tmux-pick" "pick.py" "Fuzzy pickers for tmux sessions, windows, and project directories")
    (tmuxCommand "tmux-jump" "jump.py" "tmux Quick Jump (Ctrl-a Space) and window colors; run by tmux")
  ];

  xdg.configFile."tmux/task-indicator".source = indicator;
  xdg.configFile."tmux/codex-status".source = codexStatus;
  xdg.configFile."fish/functions/codex.fish".source = ../fish/functions/codex.fish;

  # Run after Home Manager has removed the old settings.json symlink.
  home.activation.claudeCodeSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${pkgs.python3}/bin/python3 ${../scripts/update-claude-settings.py} \
      "$HOME/.claude/settings.json" ${claudeDefaults} \
      ${lib.escapeShellArg indicatorCommand} ${lib.escapeShellArg builtins.storeDir}
  '';
}
