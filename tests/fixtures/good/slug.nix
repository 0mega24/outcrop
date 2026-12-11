# A droplet from a DigitalOcean slug, with no key and no image of ours.
{
  outcrop.droplets.edge = {
    region = "nyc3";
    size = "s-2vcpu-2gb";
    image = "ubuntu-24-04-x64";
    ipv6 = false;
    monitoring = false;
    backups = true;
    preventDestroy = false;
    vpc = "00000000-0000-4000-8000-000000000001";
  };
}
