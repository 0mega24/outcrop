# expect: droplets.web: image nixos is not in region nyc3 (it is in fra1)
{
  outcrop.spaces.images.region = "fra1";
  outcrop.images.nixos = {
    file = ../image.qcow2.gz;
    bucket = "images";
    regions = [ "fra1" ];
  };
  outcrop.droplets.web = {
    region = "nyc3";
    size = "s";
    image = "nixos";
  };
}
