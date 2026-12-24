# goodix-5125-flake

NixOS module for the Goodix 27c6:5125 fingerprint reader. It packages
[Rockytkg/goodix-linux-27c6-5125](https://github.com/Rockytkg/goodix-linux-27c6-5125)
at a pinned commit, with these safety changes:

- The vendor firmware is removed, so the driver cannot erase or flash the sensor.
- The driver will not overwrite the sensor's pairing key unless you allow it. When
  you do, it writes at most once per fprintd start, keeps the sensor's Windows
  pairing record unchanged, and backs that record up first.

## Use

```nix
inputs.goodix-5125 = {
  url = "path:/path/to/goodix-5125-flake"; # or your git remote
  inputs.nixpkgs.follows = "nixpkgs";
};

# in the system's modules list
inputs.goodix-5125.nixosModules.default
{
  hardware.goodix-5125 = {
    enable = true;
    debug = true; # until it works
  };
}
```

While enabled, fprintd supports only this reader.

## First start

1. `nixos-rebuild test`, then `fprintd-enroll` (15 to 30 presses; move the finger slightly each time).
2. `journalctl -b -u fprintd` shows the firmware version and any refusal.
3. If it says "refusing to overwrite", set `allowPairingKeyWrite = true`, rebuild and
   enroll again. The journal should say "new pairing key written and confirmed by the
   sensor". Then set it back to `false`. Windows writes its own key when it runs, so
   on a dual-boot machine the option is needed again after each Windows boot.
4. Run `fprintd-verify` with the enrolled finger, then try at least 20 presses with
   other fingers. None should match.
5. Add services to `pamServices`, for example `[ "swaylock" ]`.

GDM and KDE's lock screen use their own fingerprint PAM services, which NixOS
turns on with fprintd whatever `pamServices` says.

`/var/lib/fprint` holds the pairing key, the Windows record backup and fingerprint templates. Keep it out of
shared backups.

## Update

Read the upstream diff first, especially `goodix_fwupdate.c`, `goodix_init.c` and
`goodix_psk.c`. Then change `rev` in `package.nix`, set `hash = ""`, build, and paste
the hash Nix prints. The build fails if the patch stops applying or flashing code returns.
