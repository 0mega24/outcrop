# outcrop

DigitalOcean from Nix data, through an OpenTofu plan. Droplets, custom images, firewalls, reserved
IPs, SSH keys and Spaces buckets are typed and checked; every other DigitalOcean resource works
through the raw layer. Droplets boot a generic NixOS image that outcrop builds and uploads, so no
nixos-infect is needed. Provider: `digitalocean/digitalocean` 2.108.0 from nixpkgs.

Built on [bedrock](https://github.com/0mega24/bedrock), like
[quarry](https://github.com/0mega24/quarry) (Proxmox VE) and
[slate](https://github.com/0mega24/slate) (Cloudflare).

## Install

```nix
{
  inputs.outcrop.url = "github:0mega24/outcrop";

  outputs = { nixpkgs, outcrop, ... }: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
  in {
    # The configuration outcrop plans: `outcrop plan .#digitalocean`.
    packages.${system}.digitalocean = outcrop.lib.config {
      inherit pkgs;
      modules = [ ./digitalocean.nix ];
    };
  };
}
```

The CLI is `packages.<system>.outcrop`.

## Example

Every object has `import = null | "<id>"`. With an ID, an `import` block takes the existing
object into the state, so the first plan shows no change. The ID of a Spaces bucket is
`<region>,<name>`. An assignment of a reserved IP is imported when the IP and its droplet both
have an `import`.

```nix
{
  outcrop.sshKeys.admin.publicKey = "ssh-ed25519 AAAA... admin@example.com";

  outcrop.spaces.images.region = "fra1";                  # acl = "private" by default

  outcrop.images.nixos = {
    file = outcrop.lib.bootstrapImage { inherit nixpkgs system; }.file;
    bucket = "images";                                     # a name in outcrop.spaces
    regions = [ "fra1" ];
  };

  outcrop.droplets.web = {
    region = "fra1";
    size = "s-1vcpu-1gb";
    image = "nixos";                                       # a name in images, or a slug
    sshKeys = [ "admin" ];
    # ipv6 = true; monitoring = true; backups = false; vpc = null; tags = [ ];
    # userData = null; preventDestroy = true;
  };

  outcrop.reservedIps.web = { region = "fra1"; droplet = "web"; };

  outcrop.firewalls.web = {
    droplets = [ "web" ];
    inbound = [ { protocol = "tcp"; ports = "22"; addresses = [ "192.0.2.0/24" ]; } ];
    outbound = [ { protocol = "udp"; ports = "53"; addresses = [ "0.0.0.0/0" ]; } ];
  };

}
```

The reserved IP (`digitalocean_reserved_ip.<name>.ip_address`) is the value that other tools read,
for example slate's DNS records.

## Commands

| Command | What it does |
|---|---|
| `outcrop plan .#digitalocean` | Builds the configuration, plans, and saves the plan (exit 2: changes) |
| `outcrop apply` | Applies the saved plan only; refuses when the configuration changed |
| `outcrop state save FILE` / `restore FILE` | The state, encrypted with sops (sops from your PATH) |
| `outcrop state list\|show\|rm\|mv` | OpenTofu state commands in the work folder |

The work folder is `${XDG_STATE_HOME:-$HOME/.local/state}/outcrop`, or `$OUTCROP_DIR`.

### The image flow

1. Build the bootstrap image once: `nix build .#bootstrap-image`. It is minimal NixOS from nixpkgs'
   `digital-ocean-image.nix`. DigitalOcean's metadata gives the droplet its SSH keys at first boot.
   It has no host config, no keys and no secrets. Rebuild it only on a NixOS release change.
2. Put it in the data as `images.<name>.file`. OpenTofu uploads it to the bucket as
   `outcrop/<name>-<store hash>.qcow2.gz` and DigitalOcean imports it from there as a custom
   image. A new file gives a new key and a new custom image. The new one is made before the old
   one goes.
3. A droplet that uses the image never changes when the image changes: `image`, `ssh_keys` and
   `user_data` are in `ignore_changes`. The provider cannot read the last two back after an import,
   and a change to them would replace the droplet.
4. The host config goes on after creation: `nixos-rebuild switch --target-host root@<ip>
   --flake .#<host>`. A host's own config never goes into an uploaded image.

An imported image (`import` set) is not uploaded again, and its `url` is ignored.

### The image object is public-read

DigitalOcean imports a custom image only from a URL that it can read, so the object has
`acl = "public-read"`. That is safe because the bootstrap image is generic: it has no host config,
no keys and no secrets. Do not set `images.<name>.file` to an image with host data in it.

## Raw layer

```nix
outcrop.resources.digitalocean_domain.example.name = "example.com";
outcrop.imports = [ { to = "digitalocean_domain.example"; id = "example.com"; } ];
```

A raw object with the same type and name as a typed one is an error.

## Checks

Each error names the object. Only what the API refuses:

- a name that is not in the data: `droplets.*.image` (and not a slug), `sshKeys`,
  `reservedIps.*.droplet`, `firewalls.*.droplets`, `images.*.bucket`;
- a droplet in a region that its custom image is not in; a reserved IP in another region than its
  droplet;
- a firewall rule: icmp with ports, tcp or udp without ports, no source (inbound) or no
  destination (outbound);
- a droplet name that is not a valid host name; a bucket name that is not 3 to 63 lower case
  letters, digits and `-`;
- one droplet with two reserved IPs.

## Token

The token is `DIGITALOCEAN_TOKEN`. Images and buckets also need the Spaces keys
`SPACES_ACCESS_KEY_ID` and `SPACES_SECRET_ACCESS_KEY`; the provider reads them from the
environment. Nothing is read from disk. The state is kept outside this repo.

## Develop

| Command | What it does |
|---|---|
| `make check` | The merge gate: format, lint, tests, build |
| `make test` | Fixtures, golden files, `tofu validate`; no DigitalOcean account |
| `make fmt` / `make check format` | Format / check the format |

## License

Apache-2.0. Copyright 2026 Sean Lidy (0mega24/omega24). See [LICENSE](LICENSE).
