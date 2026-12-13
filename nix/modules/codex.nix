{
  config,
  lib,
  pkgs,
  ...
}: let
  agentsSource = ../../files/.codex/agents;
  skillsSource = ../../files/.agents/skills;
  agentFiles = builtins.attrNames (
    lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".toml" name) (
      builtins.readDir agentsSource
    )
  );
  listFiles = dir: prefix: lib.concatLists (lib.mapAttrsToList (name: type:
    if type == "directory"
    then listFiles (dir + "/${name}") "${prefix}${name}/"
    else if type == "regular"
    then ["${prefix}${name}"]
    else []
  ) (builtins.readDir dir));
  skillFiles = listFiles skillsSource "";
  prepareSkillDirectory = ''
    skill_dir="${config.home.homeDirectory}/.agents/skills"
    if [ -L "$skill_dir" ]; then
      $DRY_RUN_CMD ${pkgs.coreutils}/bin/rm "$skill_dir"
    fi
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/mkdir -p "$skill_dir"
  '';
  installFiles = lib.concatMapStringsSep "\n" (entry: ''
    target_file="${config.home.homeDirectory}/${entry.target}"
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/install -Dm0644 \
      ${entry.source} \
      "$target_file.tmp"
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/mv -f "$target_file.tmp" "$target_file"
  '') (
    map (file: { source = agentsSource + "/${file}"; target = ".codex/agents/${file}"; }) agentFiles
    ++ map (file: { source = skillsSource + "/${file}"; target = ".agents/skills/${file}"; }) skillFiles
    ++ [{ source = ../../files/.codex/AGENTS.md; target = ".codex/AGENTS.md"; }]
  );
in {
  home.activation.installCodexFiles = lib.hm.dag.entryAfter ["linkGeneration"] (prepareSkillDirectory + installFiles);
}
