# expect: firewalls.fw.inbound[0]: tcp needs ports
{
  outcrop.firewalls.fw.inbound = [
    {
      protocol = "tcp";
      addresses = [ "192.0.2.1" ];
    }
  ];
}
