# expect: reservedIps.ip: region nyc3 is not the region of droplet web (fra1)
{
  outcrop.droplets.web = {
    region = "fra1";
    size = "s-1vcpu-1gb";
    image = "ubuntu-24-04-x64";
  };
  outcrop.reservedIps.ip = {
    region = "nyc3";
    droplet = "web";
  };
}
