# What the DigitalOcean API refuses and option types cannot say. Each error names the object.
{ lib }:
cfg:
let
  inherit (lib) optional optionals;

  matches = re: s: builtins.match re s != null;

  # DigitalOcean slugs are lower case words joined by -. A name that is not in `images` and has
  # another shape cannot be a slug.
  isSlug = matches "[a-z0-9]+(-[a-z0-9]+)*";

  # Names that are not in the data, from the option that holds them.
  unknown =
    where: option: set: names:
    lib.concatMap (n: optional (!(set ? ${n})) "${where}: ${n} is not in outcrop.${option}") names;

  perKey = f: set: lib.concatLists (lib.mapAttrsToList f set);

  droplet =
    name: d:
    let
      where = "droplets.${name}";
      custom = cfg.images.${d.image} or null;
    in
    optional (
      !matches "[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?" name
    ) "${where}: ${name} is not a valid host name"
    ++ optional (
      custom == null && !isSlug d.image
    ) "${where}: image ${d.image} is not in outcrop.images and is not an image slug"
    ++
      optional (custom != null && !lib.elem d.region custom.regions)
        "${where}: image ${d.image} is not in region ${d.region} (it is in ${lib.concatStringsSep ", " custom.regions})"
    ++ unknown where "sshKeys" cfg.sshKeys d.sshKeys;

  ruleErrors =
    where: dir: rules:
    lib.concatLists (
      lib.imap0 (
        i: r:
        let
          at = "${where}.${dir}[${toString i}]";
          side = if dir == "inbound" then "source" else "destination";
        in
        optional (r.protocol == "icmp" && r.ports != null) "${at}: icmp has no ports"
        ++ optional (r.protocol != "icmp" && r.ports == null) "${at}: ${r.protocol} needs ports"
        ++ optional (
          r.addresses == [ ] && r.droplets == [ ] && r.tags == [ ]
        ) "${at}: no ${side} (addresses, droplets or tags)"
        ++ unknown at "droplets" cfg.droplets r.droplets
      ) rules
    );

  firewall =
    name: f:
    let
      where = "firewalls.${name}";
    in
    unknown where "droplets" cfg.droplets f.droplets
    ++ ruleErrors where "inbound" f.inbound
    ++ ruleErrors where "outbound" f.outbound;

  image =
    name: i:
    optional (
      !(cfg.spaces ? ${i.bucket})
    ) "images.${name}: bucket ${i.bucket} is not in outcrop.spaces";

  reservedIp =
    name: r:
    let
      where = "reservedIps.${name}";
      d = cfg.droplets.${r.droplet} or null;
    in
    optionals (r.droplet != null) (
      unknown where "droplets" cfg.droplets [ r.droplet ]
      ++ optional (
        d != null && d.region != r.region
      ) "${where}: region ${r.region} is not the region of droplet ${r.droplet} (${d.region})"
    );

  # A droplet has one reserved IP.
  twice = lib.concatLists (
    lib.mapAttrsToList
      (
        d: group:
        optional (
          lib.length group > 1
        ) "droplets.${d}: has more than one reserved IP (${lib.concatStringsSep ", " group})"
      )
      (
        lib.mapAttrs (_: map (x: x.name)) (
          lib.groupBy (x: x.droplet) (
            lib.mapAttrsToList (name: r: {
              inherit name;
              inherit (r) droplet;
            }) (lib.filterAttrs (_: r: r.droplet != null) cfg.reservedIps)
          )
        )
      )
  );

  space =
    name: _:
    optional (
      !matches "[a-z0-9-]{3,63}" name
    ) "spaces.${name}: a bucket name is 3 to 63 lower case letters, digits and -";
in
perKey droplet cfg.droplets
++ perKey image cfg.images
++ perKey reservedIp cfg.reservedIps
++ twice
++ perKey firewall cfg.firewalls
++ perKey space cfg.spaces
