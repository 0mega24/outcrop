# expect: firewalls.fw.inbound[0]: icmp has no ports
{
  outcrop.firewalls.fw.inbound = [
    {
      protocol = "icmp";
      ports = "22";
      addresses = [ "192.0.2.1" ];
    }
  ];
}
