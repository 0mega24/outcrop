# expect: droplets.web: admin is not in outcrop.sshKeys
{
  outcrop.droplets.web = {
    region = "fra1";
    size = "s";
    image = "debian-12-x64";
    sshKeys = [ "admin" ];
  };
}
