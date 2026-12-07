{ self, ... }: {
  flake.nixosModules.juri = { config, ... }: {
    imports = [ self.nixosModules.customGroups ];

    users.users.juri = {
      isNormalUser = true;
      description = "Juri Furer";
      extraGroups = [
        "networkmanager"
        "wheel"
      ]
      ++ config.customGroups.extraGroups;
    };

    nix.settings.trusted-users = [
      "juri"
    ];
  };

  flake.homeModules.juri = { ... }: {
    imports = with self.homeModules; [
      vscode
      nix
      treefmt
      git
      fish
      tmux
      alacritty
      # TODO: Fix duplicate deps for this module
      # c
      k8s
      csharp
      rust
      just
      js
      vue
      java
      obsidian
      noctalia
      devenv-sh
      fonts

      self.unfree
    ];

    homeModules = {
      vscode.enable = true;
      nix.enable = true;
      treefmt.enable = true;
      fish.enable = true;
      tmux.enable = true;
      alacritty.enable = true;
      # c.enable = true;
      k8s.enable = true;
      csharp.enable = true;

      git = {
        enable = true;

        user = {
          name = "Juri Furer";
          email = "juri.furer@pm.me";
        };

        signing = {
          enable = true;
          publichSshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICvzuc7DTJjkOKdXUZzUJYN7d0M8FZklPQrtyZb8TEXM juri@ronin";
        };
      };
    };

    home.username = "juri";
    home.homeDirectory = "/home/juri";

    # DO NOT MODIFY THIS UNLESS YOU KNOW WHAT YOU ARE DOING
    home.stateVersion = "25.05";
    programs.home-manager.enable = true;
  };
}
