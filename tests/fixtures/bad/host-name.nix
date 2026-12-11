# expect: droplets.-web: -web is not a valid host name
{
  outcrop.droplets."-web" = {
    region = "fra1";
    size = "s";
    image = "debian-12-x64";
  };
}
