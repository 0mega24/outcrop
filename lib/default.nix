# outcrop's lib: DigitalOcean droplets, images, firewalls, reserved IPs, keys and Spaces as
# bedrock data.
{ lib, mkTool }:
let
  # Also the version in nixpkgs (flake.nix checks that they match).
  providerVersion = "2.108.0";
in
mkTool {
  name = "outcrop";
  schema = ./schema.nix;
  checks = import ./checks.nix { inherit lib; };
  render = import ./render.nix { inherit lib providerVersion; };
}
// {
  inherit providerVersion;
  bootstrapImage = import ./bootstrap-image.nix;
}
