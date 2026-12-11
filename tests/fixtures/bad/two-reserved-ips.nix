# expect: droplets.web: has more than one reserved IP (a, b)
{
  outcrop.droplets.web = {
    region = "fra1";
    size = "s-1vcpu-1gb";
    image = "ubuntu-24-04-x64";
  };
  outcrop.reservedIps.a = {
    region = "fra1";
    droplet = "web";
  };
  outcrop.reservedIps.b = {
    region = "fra1";
    droplet = "web";
  };
}
