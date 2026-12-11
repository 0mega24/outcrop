# expect: outcrop.resources.digitalocean_droplet.web is also made by the typed options
{
  outcrop.droplets.web = {
    region = "fra1";
    size = "s-1vcpu-1gb";
    image = "ubuntu-24-04-x64";
  };
  outcrop.resources.digitalocean_droplet.web = {
    name = "web";
  };
}
