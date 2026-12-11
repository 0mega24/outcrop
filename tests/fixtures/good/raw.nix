# The rest of the provider goes through the raw layer.
{
  outcrop.droplets.web = {
    region = "fra1";
    size = "s-1vcpu-1gb";
    image = "ubuntu-24-04-x64";
  };
  outcrop.resources.digitalocean_domain.example = {
    name = "example.com";
  };
  outcrop.imports = [
    {
      to = "digitalocean_domain.example";
      id = "example.com";
    }
  ];
}
