# expect: reservedIps.ip: nope is not in outcrop.droplets
{
  outcrop.reservedIps.ip = {
    region = "fra1";
    droplet = "nope";
  };
}
