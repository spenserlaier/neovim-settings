# Extracts what a Home Manager configuration installs, as plain data.
# scripts/inventory.py applies this to each flake target and formats the result.
config:
let
  name = p: p.pname or (builtins.parseDrvName p.name).name;
  describe = p: {
    name = name p;
    description = p.meta.description or "";
    repoCommand = p.meta.repoCommand or false;
    repoSource = p.meta.repoSource or "";
  };
  # Some removed program modules throw when their options are read.
  enabled = n: let r = builtins.tryEval (config.programs.${n}.enable or false); in r.success && r.value == true;
in
{
  home = config.home.homeDirectory;
  packages = map describe config.home.packages;
  programs = builtins.filter enabled (builtins.attrNames config.programs);
  files = builtins.attrNames config.home.file;
  activation = builtins.attrNames config.home.activation;
  fishFunctions = builtins.attrNames config.programs.fish.functions;
  jjAliases = builtins.attrNames (config.programs.jujutsu.settings.aliases or { });
  neovimTools = map describe config.programs.neovim.extraPackages;
  neovimNixPlugins = map (p: {
    name = name p;
    dependencies = map name (p.passthru.dependencies or [ ]);
  }) (map (p: p.plugin or p) config.programs.neovim.plugins);
}
