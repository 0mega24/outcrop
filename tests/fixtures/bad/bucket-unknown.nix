# expect: images.nixos: bucket nope is not in outcrop.spaces
{
  outcrop.images.nixos = {
    file = ../image.qcow2.gz;
    bucket = "nope";
    regions = [ "fra1" ];
  };
}
