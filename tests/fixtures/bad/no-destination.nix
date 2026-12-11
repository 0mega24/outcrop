# expect: firewalls.fw.outbound[0]: no destination
{
  outcrop.firewalls.fw.outbound = [
    {
      protocol = "udp";
      ports = "53";
    }
  ];
}
