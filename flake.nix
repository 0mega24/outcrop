{
  description = "outcrop: DigitalOcean droplets, images, firewalls and Spaces from Nix data, through an OpenTofu plan";

  inputs = {
    bedrock.url = "github:0mega24/bedrock";
    nixpkgs.follows = "bedrock/nixpkgs";
  };

  outputs =
    {
      self,
      bedrock,
      nixpkgs,
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      lib = import ./lib {
        inherit (nixpkgs) lib;
        inherit (bedrock.lib) mkTool;
      };
      provider = pkgs.terraform-providers.digitalocean_digitalocean;
      bootstrap = lib.bootstrapImage { inherit nixpkgs system; };
    in
    # The data names this provider version; the plugin that OpenTofu runs must be the same.
    assert provider.version == lib.providerVersion;
    {
      inherit lib;

      packages.${system} = {
        outcrop = bedrock.lib.mkPackage {
          inherit pkgs;
          name = "outcrop";
          version = "0.1.0";
          plugins = p: [ p.digitalocean_digitalocean ];
          # The Spaces keys (SPACES_ACCESS_KEY_ID, SPACES_SECRET_ACCESS_KEY) are only needed for
          # images and spaces, so they are not required here.
          env = [ "DIGITALOCEAN_TOKEN" ];
        };
        bootstrap-image = bootstrap.package;
        default = self.packages.${system}.outcrop;
      };

      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = [
          (pkgs.opentofu.withPlugins (p: [ p.digitalocean_digitalocean ]))
          bedrock.packages.${system}.fixtures
          pkgs.nixfmt
          pkgs.statix
          pkgs.deadnix
          pkgs.jq
        ];
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
