{ config, pkgs, ... }:

{
  home.username = "thomaslucking";
  home.homeDirectory = "/Users/thomaslucking";
  home.stateVersion = "25.05";

  # Plain config files copied read-only from this repo into ~/.config.
  # Anything an app rewrites at runtime (zed settings, fish_variables, claude settings)
  # must NOT go here. Use config.lib.file.mkOutOfStoreSymlink for those instead.
  xdg.configFile = {
    "fish/config.fish".source = ./fish/config.fish;
    "starship.toml".source = ./starship.toml;
    "helix/config.toml".source = ./helix/config.toml;
    "git/ignore".source = ./git/ignore;
  };

  # Remaining TODO, in order:
  #   - kitty/kitty.conf, aerospace/aerospace.toml, sketchybar/ (mutable: use mkOutOfStoreSymlink)
  #   - claude/ -> ~/.claude (mkOutOfStoreSymlink)
  #   - zed/settings.json (mkOutOfStoreSymlink)

  programs.home-manager.enable = true;
}
