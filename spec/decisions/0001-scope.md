# 0001: scope of outcrop

Status: accepted, 2026-12-11

## Decision

- Outcrop makes SSH keys, Spaces buckets, custom images (with the bucket object that holds the
  file), droplets, reserved IPs with their assignments, and firewalls. Other resources use
  bedrock's raw layer.
- Outcrop has one flake input: bedrock (the core), with nixpkgs taken from it. Provider:
  `digitalocean/digitalocean` from nixpkgs, version in `lib/default.nix`; the flake fails to
  evaluate when nixpkgs has another version.
- No Go code: the provider uploads the image file. The package is bedrock's generic binary.
- Objects that are not in the data are left alone. Existing objects come in by `import` blocks, so
  the first plan shows no change.
- Checks cover only what the API refuses. A rule that only limits is not a check.
- The token comes from `DIGITALOCEAN_TOKEN`, the Spaces keys from `SPACES_ACCESS_KEY_ID` and
  `SPACES_SECRET_ACCESS_KEY`. State is kept outside this repo.
- A droplet ignores changes to `image`, `ssh_keys` and `user_data`. An image change is a deploy
  (`nixos-rebuild --target-host`), never a new droplet.

## The bootstrap image

- Outcrop has one generic image: minimal NixOS from `digital-ocean-image.nix`. DigitalOcean's
  metadata gives the SSH keys at first boot. It has no host config, no keys and no secrets. The
  same image serves every droplet. Rebuild it only on a NixOS release change.
- The image object is `public-read`, because DigitalOcean imports a custom image only from a URL it
  can read. This is safe only because the image is generic.
- A host's own NixOS config never goes into an image that this tool uploads. The host config goes
  on after creation with `nixos-rebuild --target-host`.

## Why

A droplet is a long-lived machine with data. Replacing it for an image change would destroy that
data, so image changes are ignored and the config is deployed in place. A generic image has nothing
to leak, so a public object costs nothing, and one image for every host means one upload.
