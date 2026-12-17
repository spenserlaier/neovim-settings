{ lib, pkgs, ... }:

let
  # Marks a command written in this repository. INSTALLED.md lists these
  # with their descriptions (see scripts/inventory.py).
  repoCommand = description: lib.addMetaAttrs { inherit description; repoCommand = true; };
in
{
  imports = [ ./fonts.nix ./opencode.nix ./sioyek.nix ./tmux-task-indicator.nix ];

  # Keep this at the version used for the first Home Manager activation.
  home.stateVersion = "26.05";

  # Let Nix-installed graphical programs use the host's Mesa drivers on
  # non-NixOS Linux. Run the printed setup command once per host; see docs/install.md.
  targets.genericLinux.gpu.enable = pkgs.stdenv.hostPlatform.isLinux;

  # Use Readline/libedit editing in Python instead of the newer PyREPL.
  home.sessionVariables.PYTHON_BASIC_REPL = "1";

  # EDITOR is supplied by programs.neovim.defaultEditor below.
  home.sessionVariables = {
    VISUAL = "nvim";
    SYSTEMD_EDITOR = "nvim";
  };

  # libedit uses a separate configuration from GNU Readline (notably on macOS).
  home.file.".editrc".text = ''
    bind -v
  '';

  # The Racket language server's fixw indenter reads rules from ancestor
  # .lispwords files. PLAI forms need body indentation rather than call alignment.
  home.file.".lispwords".text = ''
    (type-case 2)
    (define-type 1)
  '';

  # General-purpose command-line tools available outside program-specific
  # wrappers as well as inside editors and shells.
  home.packages = with pkgs; [
    bat
    carapace
    (repoCommand "Print selected tmux and Fish shortcuts (cheat-sheet tmux|fish for one)" (writeShellScriptBin "cheat-sheet" ''
      exec ${python3}/bin/python3 ${../scripts/cheat-sheet.py} ${../tmux/common.conf} ${../fish/interactive.fish} "$@"
    ''))
    clang
    clang-tools
    (callPackage ./codex-package.nix { })
    delta
    eza
    fd
    fzf
    fx
    gnumake
    jj-starship
    (repoCommand "fzf with vi-style insert/normal modes; every picker here uses it" (writeScriptBin "vi-fzf" ''
      #!${python3}/bin/python3
      ${builtins.readFile ../scripts/vi-fzf.py}
    ''))
    (repoCommand "Review the current jj change by file or hunk, with diff previews (jjr -h)" (writeScriptBin "jjr" ''
      #!${python3}/bin/python3
      ${builtins.readFile ../scripts/jjr.py}
    ''))
    (repoCommand "Starship helper: print the nearby remote jj bookmarks row" (writeScriptBin "jj-remote-prompt" ''
      #!${python3}/bin/python3
      ${builtins.readFile ../starship/jj-remote-prompt.py}
    ''))
    jq
    lazygit
    # pdfinfo/pdftotext for opi previews.
    poppler-utils
    ripgrep
    sd
    tree
    tree-sitter
    unzip
    zoxide
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    pkgs.thunderbird
    pkgs.wl-clipboard
    pkgs.xclip
  ];

  programs = {
    atuin = {
      enable = true;
      enableFishIntegration = true;
      package = import ./atuin-package.nix { inherit pkgs; };
      settings = builtins.fromTOML (builtins.readFile ../atuin/config.toml);
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    fish = {
      enable = true;
      shellInit = ''
        if test -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
          source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
        end
        if test -d "$HOME/.nix-profile/bin"
          set -gx PATH "$HOME/.nix-profile/bin" (string match -v -- "$HOME/.nix-profile/bin" $PATH)
        end
      '';
      interactiveShellInit = builtins.readFile ../fish/interactive.fish;
    };

    git = {
      enable = true;
      settings = {
        user = {
          name = "Spenser Laier";
          email = "spenserlaier@gmail.com";
        };
        core.pager = "delta";
        interactive.diffFilter = "delta --color-only";
        delta = {
          navigate = true;
          side-by-side = true;
          line-numbers = true;
        };
      };
    };

    home-manager.enable = true;

    jujutsu = {
      enable = true;
      settings = builtins.fromTOML (builtins.readFile ../jujutsu/.jjconfig.toml);
    };

    neovim = {
      enable = true;
      defaultEditor = true;
      withNodeJs = false;
      withPython3 = false;
      withRuby = false;
      # nvim/ supplies init.lua, so pass Home Manager's generated settings (which
      # disable the providers above) through the wrapper rather than a second init.lua.
      sideloadInitLua = true;
      plugins = [
        (pkgs.vimPlugins.nvim-treesitter.withPlugins (parsers: with parsers; [
          bash
          c
          diff
          fish
          html
          htmldjango
          javascript
          lua
          markdown
          markdown_inline
          python
          racket
          tsx
          typescript
          yaml
        ]))
      ];
      extraPackages = with pkgs; [
        bash-language-server
        clang
        clang-tools
        fd
        git
        gnumake
        lua-language-server
        markdownlint-cli
        pyright
        python3Packages.python-lsp-server
        ripgrep
        shellcheck
        shfmt
        stylua
        taplo
        tree-sitter
        typescript
        typescript-language-server
        unzip
        yaml-language-server
      ];
    };

    readline = {
      enable = true;
      variables.editing-mode = "vi";
    };

    starship = {
      enable = true;
      enableFishIntegration = true;
      settings = builtins.fromTOML (builtins.readFile ../starship/starship.toml);
    };

    tmux = {
      enable = true;
      shell = "${pkgs.fish}/bin/fish";
      extraConfig = builtins.readFile ../tmux/common.conf;
      plugins = with pkgs.tmuxPlugins; [
        resurrect
        continuum
      ];
    };

    # File manager; `y` opens it and changes to the last directory on quit.
    yazi = {
      enable = true;
      enableFishIntegration = true;
      settings = builtins.fromTOML (builtins.readFile ../yazi/yazi.toml);
    };
  };

  xdg.configFile = {
    "fish/functions/opi.fish".source = ../fish/functions/opi.fish;
    "fish/tmux-sessionizer.fish" = {
      source = ../fish/tmux-sessionizer.fish;
      executable = true;
    };
    "fish/tmux-picker.fish" = {
      source = ../fish/tmux-picker.fish;
      executable = true;
    };
    "fish/tmux-window-colors.fish" = {
      source = ../fish/tmux-window-colors.fish;
      executable = true;
    };
    "fish/tmux-window-hints.fish" = {
      source = ../fish/tmux-window-hints.fish;
      executable = true;
    };
    "kitty/kitty.conf" = {
      text = builtins.replaceStrings
        [ "font_size 24" ]
        [ "font_size ${if pkgs.stdenv.hostPlatform.isLinux then "20" else "24"}" ]
        (builtins.readFile ../kitty/kitty.conf);
      force = true;
    };
    "kitty/current-theme.conf".source = ../kitty/current-theme.conf;
    "kitty/open-actions.conf".source = ../kitty/open-actions.conf;
    "nvim".source = ../nvim;
  };
}
