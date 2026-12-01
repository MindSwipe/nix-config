{ self, ... }: {
  flake.nixosModules.linux-id =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.programs.linux-id = {
        auth = lib.mkOption {
          type = lib.types.enum [
            "pinentry"
            "fprintd"
          ];
          default = "fprintd";
          description = "User presence method. 'fprintd' sets the UV flag";
        };

        pinentryPackage = lib.mkOption {
          type = lib.types.package;
          default = pkgs.pinentry;
          description = "Pinentry package to use whe auth is 'pinentry'";
        };
      };

      config =
        let
          cfg = config.programs.linux-id;
          linux-id = self.packages.${pkgs.stdenv.hostPlatform.system}.linux-id;
        in
        {
          environment.systemPackages = [ linux-id ];

          # TPM backed keystore
          security.tpm2.enable = true;

          # Ensure that uhid is installed
          boot.kernelModules = [ "uhid" ];

          # Let the active-session user open /dev/uhid and the TPM RM.
          # Must be a *package* rule file (lib/udev/rules.d/70-*), not extraRules:
          # extraRules land in 99-local.rules, which runs after 73-seat-late,
          # where the uaccess tag gets turned into ACLs.
          services.udev.packages = [
            (pkgs.writeTextDir "lib/udev/rules.d/70-linux-id.rules" ''
              KERNEL=="uhid", SUBSYSTEM=="misc", TAG+="uaccess"
              KERNEL=="tpmrm[0-9]*", SUBSYSTEM=="tpmrm", TAG+="uaccess"
            '')
          ];

          services.fprintd.enable = cfg.auth == "fprintd";

          systemd.user.services.linux-id = {
            description = "linux-id TPM-backed FIDO2/CTAP2 token";
            wantedBy = [ "graphical-session.target" ];
            partOf = [ "graphical-session.target" ];
            after = [ "graphical-session.target" ];

            environment = lib.mkIf (cfg.auth == "pinentry") {
              PINENTRY_PATH = lib.getExe cfg.pinentryPackage;
            };

            serviceConfig = {
              ExecStart = "${lib.getExe linux-id} --auth ${cfg.auth}";
              Restart = "on-failure";
              RestartSec = 2;

              NoNewPrivileges = true;
              PrivateTmp = true;
              RestrictAddressFamilies = [ "AF_UNIX" ];
              LockPersonality = true;
              MemoryDenyWriteExecute = true;
            };
          };
        };
    };

  perSystem = { pkgs, ... }: {
    packages.linux-id = pkgs.buildGoModule rec {
      pname = "linux-id";
      version = "0.2.4";

      src = pkgs.fetchFromGitHub {
        owner = "matejsmycka";
        repo = "linux-id";
        rev = "v${version}";
        hash = "sha256-zDlZrQLPi3Y/ntoAGCTyMUJ2j/Zzm0gax8y2MjyIGSk=";
      };

      vendorHash = "sha256-G+MNVGrTAiWhJ4XQa5dQ0ChhHTSvO5VMQ/Cy5CWP7tk=";

      meta = {
        description = "TPM-backed FIDO2/CTAP2 token with optional fprintd user verification";
        homepage = "https://github.com/matejsmycka/linux-id";
        mainProgram = "linux-id";
      };
    };
  };
}
