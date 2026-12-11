# Objects that exist now are taken by import blocks; an imported image is not uploaded again.
{
  outcrop.sshKeys.admin = {
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFixtureKeyFixtureKeyFixtureKeyFixtureKey admin@example.com";
    import = "30000001";
  };
  outcrop.spaces.images = {
    region = "fra1";
    import = "fra1,images";
  };
  outcrop.images.nixos = {
    file = ../image.qcow2.gz;
    bucket = "images";
    regions = [ "fra1" ];
    import = "40000001";
  };
  outcrop.droplets.web = {
    region = "fra1";
    size = "s-1vcpu-1gb";
    image = "nixos";
    sshKeys = [ "admin" ];
    import = "50000001";
  };
  outcrop.reservedIps.web = {
    region = "fra1";
    droplet = "web";
    import = "192.0.2.10";
  };
  # The droplet of this IP is new, so the assignment is not imported.
  outcrop.droplets.api = {
    region = "fra1";
    size = "s-1vcpu-1gb";
    image = "ubuntu-24-04-x64";
  };
  outcrop.reservedIps.api = {
    region = "fra1";
    droplet = "api";
    import = "192.0.2.11";
  };
  outcrop.firewalls.web = {
    droplets = [ "web" ];
    inbound = [
      {
        protocol = "tcp";
        ports = "22";
        droplets = [ "api" ];
      }
    ];
    import = "00000000-0000-4000-8000-000000000002";
  };
}
