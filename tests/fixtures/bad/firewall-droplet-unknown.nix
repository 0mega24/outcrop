# expect: firewalls.fw: nope is not in outcrop.droplets
{ outcrop.firewalls.fw.droplets = [ "nope" ]; }
