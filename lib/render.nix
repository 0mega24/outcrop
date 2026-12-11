# The data as OpenTofu JSON: the DigitalOcean resources and the import blocks.
{ lib, providerVersion }:
cfg:
let
  ref =
    type: name: attr:
    "\${${type}.${name}.${attr}}";

  # A droplet image is a name in `images` (a custom image) or a slug.
  imageRef =
    image: if cfg.images ? ${image} then ref "digitalocean_custom_image" image "id" else image;

  # The store hash of the image file: a new file gives a new object key, so a new custom image.
  fileHash =
    file:
    let
      s = builtins.unsafeDiscardStringContext "${file}";
      m = builtins.match "${builtins.storeDir}/([a-z0-9]{32})-.*" s;
    in
    if m != null then builtins.head m else builtins.substring 0 32 (builtins.hashString "sha256" s);

  objectKey = name: i: "outcrop/${name}-${fileHash i.file}.qcow2.gz";

  # The bucket's own host name is the URL DigitalOcean reads the image from.
  imageUrl =
    name: i:
    "https://\${digitalocean_spaces_bucket.${i.bucket}.bucket_domain_name}/${objectKey name i}";

  sshKey = name: k: {
    inherit name;
    # The newline at the end of a key file is not part of the key.
    public_key = lib.trim k.publicKey;
  };

  # The object is public-read because DigitalOcean imports a custom image only from a URL that it
  # can read. The image is generic (no host data), so that is safe.
  imageObject = name: i: {
    region = cfg.spaces.${i.bucket}.region;
    bucket = ref "digitalocean_spaces_bucket" i.bucket "name";
    key = objectKey name i;
    source = "${i.file}";
    acl = "public-read";
    lifecycle.create_before_destroy = true;
  };

  # url is not read back after an import, so an imported image ignores it.
  customImage =
    name: i:
    {
      inherit name;
      url = imageUrl name i;
      inherit (i) regions;
      lifecycle = {
        create_before_destroy = true;
      }
      // lib.optionalAttrs (i.import != null) { ignore_changes = [ "url" ]; };
    }
    // lib.optionalAttrs (i.description != null) { inherit (i) description; }
    // lib.optionalAttrs (i.tags != [ ]) { inherit (i) tags; };

  droplet =
    name: d:
    {
      inherit name;
      inherit (d)
        region
        size
        ipv6
        monitoring
        backups
        ;
      image = imageRef d.image;
      # A droplet is never replaced for these: an image change is a deploy (nixos-rebuild
      # --target-host); the provider cannot read ssh_keys and user_data back after an import, and
      # a change to them forces a new droplet.
      lifecycle = {
        ignore_changes = [
          "image"
          "ssh_keys"
          "user_data"
        ];
      }
      // lib.optionalAttrs d.preventDestroy { prevent_destroy = true; };
    }
    // lib.optionalAttrs (d.sshKeys != [ ]) {
      ssh_keys = map (k: ref "digitalocean_ssh_key" k "id") d.sshKeys;
    }
    // lib.optionalAttrs (d.vpc != null) { vpc_uuid = d.vpc; }
    // lib.optionalAttrs (d.tags != [ ]) { inherit (d) tags; }
    // lib.optionalAttrs (d.userData != null) { user_data = d.userData; };

  assigned = lib.filterAttrs (_: r: r.droplet != null) cfg.reservedIps;

  rule =
    side: r:
    {
      inherit (r) protocol;
    }
    // lib.optionalAttrs (r.ports != null) { port_range = r.ports; }
    // lib.optionalAttrs (r.addresses != [ ]) { "${side}_addresses" = r.addresses; }
    // lib.optionalAttrs (r.droplets != [ ]) {
      "${side}_droplet_ids" = map (d: ref "digitalocean_droplet" d "id") r.droplets;
    }
    // lib.optionalAttrs (r.tags != [ ]) { "${side}_tags" = r.tags; };

  firewall =
    name: f:
    {
      inherit name;
    }
    // lib.optionalAttrs (f.droplets != [ ]) {
      droplet_ids = map (d: ref "digitalocean_droplet" d "id") f.droplets;
    }
    // lib.optionalAttrs (f.tags != [ ]) { inherit (f) tags; }
    // lib.optionalAttrs (f.inbound != [ ]) { inbound_rule = map (rule "source") f.inbound; }
    // lib.optionalAttrs (f.outbound != [ ]) { outbound_rule = map (rule "destination") f.outbound; };

  # The objects that carry an ID, as import blocks. An imported image is not uploaded again.
  importsOf =
    type: set:
    lib.mapAttrsToList (name: o: {
      to = "${type}.${name}";
      id = o.import;
    }) (lib.filterAttrs (_: o: o.import != null) set);

  # The assignment is imported only when the IP and the droplet are both adopted.
  assignmentImports = lib.mapAttrsToList (name: r: {
    to = "digitalocean_reserved_ip_assignment.${name}";
    id = "${r.import},${cfg.droplets.${r.droplet}.import}";
  }) (lib.filterAttrs (_: r: r.import != null && cfg.droplets.${r.droplet}.import != null) assigned);

  uploaded = lib.filterAttrs (_: i: i.import == null) cfg.images;
in
{
  terraform.required_providers.digitalocean = {
    source = "digitalocean/digitalocean";
    version = providerVersion;
  };
  # The token comes from DIGITALOCEAN_TOKEN; the Spaces keys from SPACES_ACCESS_KEY_ID and
  # SPACES_SECRET_ACCESS_KEY.
  provider.digitalocean = { };

  resource = {
    digitalocean_ssh_key = lib.mapAttrs sshKey cfg.sshKeys;
    digitalocean_spaces_bucket = lib.mapAttrs (name: s: {
      inherit name;
      inherit (s) region acl;
    }) cfg.spaces;
    digitalocean_spaces_bucket_object = lib.mapAttrs imageObject uploaded;
    digitalocean_custom_image = lib.mapAttrs customImage cfg.images;
    digitalocean_droplet = lib.mapAttrs droplet cfg.droplets;
    digitalocean_reserved_ip = lib.mapAttrs (_: r: { inherit (r) region; }) cfg.reservedIps;
    digitalocean_reserved_ip_assignment = lib.mapAttrs (name: r: {
      ip_address = ref "digitalocean_reserved_ip" name "ip_address";
      droplet_id = ref "digitalocean_droplet" r.droplet "id";
    }) assigned;
    digitalocean_firewall = lib.mapAttrs firewall cfg.firewalls;
  };

  import =
    importsOf "digitalocean_ssh_key" cfg.sshKeys
    ++ importsOf "digitalocean_custom_image" cfg.images
    ++ importsOf "digitalocean_droplet" cfg.droplets
    ++ importsOf "digitalocean_reserved_ip" cfg.reservedIps
    ++ assignmentImports
    ++ importsOf "digitalocean_firewall" cfg.firewalls
    ++ importsOf "digitalocean_spaces_bucket" cfg.spaces;
}
