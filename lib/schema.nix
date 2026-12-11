# The data a consumer writes: SSH keys, images, droplets, reserved IPs, firewalls and Spaces.
{ lib, ... }:
let
  inherit (lib) mkOption types;

  # An existing object that the plan takes into the state by an import block, so the first plan
  # shows no change.
  importOption = mkOption {
    type = types.nullOr types.str;
    default = null;
    example = "123456789";
    description = "The provider's ID of an object that exists now. Null for a new object.";
  };

  names =
    description:
    mkOption {
      type = types.listOf types.str;
      default = [ ];
      inherit description;
    };

  rule =
    side:
    types.submodule {
      options = {
        protocol = mkOption {
          type = types.enum [
            "tcp"
            "udp"
            "icmp"
          ];
          description = "The protocol.";
        };
        ports = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "8000-9000";
          description = "A port or a range. Not for icmp; tcp and udp need it.";
        };
        addresses = names "IP addresses or CIDR blocks of the ${side}.";
        droplets = names "Names of droplets in `outcrop.droplets`, as the ${side}.";
        tags = names "Droplet tags, as the ${side}.";
      };
    };
in
{
  options.outcrop = {
    sshKeys = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            publicKey = mkOption {
              type = types.str;
              example = "ssh-ed25519 AAAA... user";
              description = "The public key line.";
            };
            import = importOption;
          };
        }
      );
      default = { };
      description = "SSH keys, by name. The name is the OpenTofu resource name and the key's name.";
    };

    images = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            file = mkOption {
              type = types.path;
              description = ''
                An image file (qcow2.gz). Normally outcrop's bootstrap image, from
                `outcrop.lib.bootstrapImage`. Never an image with a host's own config in it: the
                object is public-read.
              '';
            };
            bucket = mkOption {
              type = types.str;
              description = "The name of a bucket in `outcrop.spaces` that holds the file.";
            };
            regions = mkOption {
              type = types.listOf types.str;
              example = [ "fra1" ];
              description = "The regions where the image is available to droplets.";
            };
            description = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "A note on the image.";
            };
            tags = mkOption {
              type = types.listOf types.str;
              default = [ ];
              description = "Tags of the image.";
            };
            import = importOption;
          };
        }
      );
      default = { };
      description = ''
        Custom images, by name. Each is uploaded to its bucket and imported by DigitalOcean from
        there. A new image file gives a new object and a new custom image; the old one stays until
        the data drops it.
      '';
    };

    droplets = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            region = mkOption {
              type = types.str;
              example = "fra1";
              description = "The region slug.";
            };
            size = mkOption {
              type = types.str;
              example = "s-1vcpu-1gb";
              description = "The size slug.";
            };
            image = mkOption {
              type = types.str;
              example = "ubuntu-24-04-x64";
              description = "A name in `outcrop.images`, or a DigitalOcean image slug.";
            };
            sshKeys = names "Names of keys in `outcrop.sshKeys`.";
            ipv6 = mkOption {
              type = types.bool;
              default = true;
              description = "Enable IPv6.";
            };
            monitoring = mkOption {
              type = types.bool;
              default = true;
              description = "Install the DigitalOcean monitoring agent.";
            };
            backups = mkOption {
              type = types.bool;
              default = false;
              description = "Enable weekly backups.";
            };
            vpc = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "The UUID of a VPC. Null for the region's default VPC.";
            };
            tags = mkOption {
              type = types.listOf types.str;
              default = [ ];
              description = "Tags of the droplet.";
            };
            userData = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "User data for first boot. Not for secrets: DigitalOcean shows it in the metadata.";
            };
            preventDestroy = mkOption {
              type = types.bool;
              default = true;
              description = "Make OpenTofu refuse to destroy the droplet.";
            };
            import = importOption;
          };
        }
      );
      default = { };
      description = ''
        Droplets, by name. The name is the droplet's host name. A later image change never
        replaces a droplet: the host config goes on with `nixos-rebuild --target-host`.
      '';
    };

    reservedIps = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            region = mkOption {
              type = types.str;
              example = "fra1";
              description = "The region slug. The droplet must be in it.";
            };
            droplet = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "The name of the droplet in `outcrop.droplets` that gets the IP.";
            };
            import = importOption;
          };
        }
      );
      default = { };
      description = "Reserved IPs, by name. `ip_address` of the resource is the value other tools read.";
    };

    firewalls = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            droplets = names "Names of droplets in `outcrop.droplets` that the firewall covers.";
            tags = names "Droplet tags that the firewall covers.";
            inbound = mkOption {
              type = types.listOf (rule "source");
              default = [ ];
              description = "Inbound rules. DigitalOcean drops all other inbound traffic.";
            };
            outbound = mkOption {
              type = types.listOf (rule "destination");
              default = [ ];
              description = "Outbound rules. DigitalOcean drops all other outbound traffic.";
            };
            import = importOption;
          };
        }
      );
      default = { };
      description = "Cloud firewalls, by name.";
    };

    spaces = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            region = mkOption {
              type = types.str;
              example = "fra1";
              description = "The Spaces region.";
            };
            acl = mkOption {
              type = types.enum [
                "private"
                "public-read"
              ];
              default = "private";
              description = "The bucket's access rule.";
            };
            import = importOption // {
              example = "fra1,my-bucket";
              description = "Region and name of a bucket that exists now, joined with a comma. Null for a new bucket.";
            };
          };
        }
      );
      default = { };
      description = "Spaces buckets, by name. The name is the bucket name: 3 to 63 lower case letters, digits and -.";
    };
  };
}
