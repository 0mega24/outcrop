# The generic bootstrap image: minimal NixOS for DigitalOcean. It has no host config, no keys and
# no secrets, so the uploaded file may be public-read. DigitalOcean's metadata gives the droplet
# its SSH keys at first boot; the host's own config goes on later with nixos-rebuild --target-host.
# Rebuild it only on a NixOS release change. Never put a host's own config into it.
{ nixpkgs, system }:
let
  os = nixpkgs.lib.nixosSystem {
    inherit system;
    modules = [
      "${nixpkgs}/nixos/modules/virtualisation/digital-ocean-image.nix"
      {
        # Fixed on purpose: the state version is a promise about disk layout, not a release tag.
        system.stateVersion = "26.11";
      }
    ];
  };
in
{
  package = os.config.system.build.image;
  # The image file inside the package, the value for `outcrop.images.<name>.file`.
  file = "${os.config.system.build.image}/${os.config.image.filePath}";
}
