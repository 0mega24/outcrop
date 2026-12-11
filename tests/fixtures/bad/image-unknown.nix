# expect: droplets.web: image Nixos Image is not in outcrop.images and is not an image slug
{
  outcrop.droplets.web = {
    region = "fra1";
    size = "s";
    image = "Nixos Image";
  };
}
