# expect: firewalls.fw.inbound[0]: no source
{
  outcrop.firewalls.fw.inbound = [
    {
      protocol = "tcp";
      ports = "22";
    }
  ];
}
