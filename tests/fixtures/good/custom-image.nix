# A droplet from a custom image, with a key, a firewall, a reserved IP and the bucket for the image.
{
  outcrop.sshKeys.admin.publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFixtureKeyFixtureKeyFixtureKeyFixtureKey admin@example.com\n";

  outcrop.spaces.images = {
    region = "fra1";
  };

  outcrop.images.nixos = {
    file = ../image.qcow2.gz;
    bucket = "images";
    regions = [ "fra1" ];
    description = "NixOS bootstrap image";
    tags = [ "bootstrap" ];
  };

  outcrop.droplets.web = {
    region = "fra1";
    size = "s-1vcpu-1gb";
    image = "nixos";
    sshKeys = [ "admin" ];
    tags = [ "web" ];
    userData = "#cloud-config\n{ }\n";
  };

  outcrop.reservedIps.web = {
    region = "fra1";
    droplet = "web";
  };

  outcrop.firewalls.web = {
    droplets = [ "web" ];
    inbound = [
      {
        protocol = "tcp";
        ports = "22";
        addresses = [ "192.0.2.0/24" ];
      }
      {
        protocol = "tcp";
        ports = "443";
        addresses = [
          "0.0.0.0/0"
          "::/0"
        ];
      }
      {
        protocol = "icmp";
        tags = [ "monitor" ];
      }
    ];
    outbound = [
      {
        protocol = "udp";
        ports = "53";
        addresses = [ "198.51.100.53" ];
      }
    ];
  };
}
