{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.hardware.goodix-5125;
in
{
  # NixOS turns fingerprints on for every PAM service (sudo included) once
  # fprintd is enabled. Make that opt-in while this module is active.
  options.security.pam.services = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        config = lib.mkIf cfg.enable { fprintAuth = lib.mkDefault false; };
      }
    );
  };

  options.hardware.goodix-5125 = {
    enable = lib.mkEnableOption "the Goodix 27c6:5125 fingerprint reader";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./package.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ./package.nix { }";
      description = "Private libfprint build that fprintd loads.";
    };

    allowPairingKeyWrite = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Let the driver write its own pairing key to the sensor when it cannot
        read a usable one. The previous key cannot be read back first, but
        the sensor's Windows pairing record is preserved, and the Windows
        driver writes its own key again when it next runs. Needed for the
        first start, and again after each Windows boot.
      '';
    };

    pamServices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "swaylock" ];
      description = "PAM services that accept a fingerprint. Others keep password only.";
    };

    debug = lib.mkEnableOption "verbose driver logging in the fprintd journal";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.services.fprintd.tod.enable;
        message = "hardware.goodix-5125 replaces libfprint and cannot be combined with services.fprintd.tod.";
      }
    ];

    services.fprintd.enable = true;

    security.pam.services = lib.genAttrs cfg.pamServices (_: {
      fprintAuth = true;
    });

    # Same mechanism as upstream's `make install`: stock fprintd, private library.
    systemd.services.fprintd.environment = {
      LD_LIBRARY_PATH = "${cfg.package}/lib";
    }
    // lib.optionalAttrs cfg.allowPairingKeyWrite { GOODIX_ALLOW_PSK_WRITE = "1"; }
    // lib.optionalAttrs cfg.debug { G_MESSAGES_DEBUG = "all"; };

    # Keep the sensor out of USB autosuspend; the driver may fail to wake it.
    services.udev.extraRules = ''
      ACTION=="add|change", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="27c6", ATTR{idProduct}=="5125", TEST=="power/control", ATTR{power/control}="on"
    '';
    powerManagement.resumeCommands = ''
      ${config.systemd.package}/bin/systemctl --no-block try-restart fprintd.service
    '';
  };
}
