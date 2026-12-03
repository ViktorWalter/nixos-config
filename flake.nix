{
  description = "V's NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    #nixpkgs.url = "github:ViktorWalter/nixpkgs/CVE-2026-35535-patch";

    # nixpkgs-old.url = "github:NixOS/nixpkgs/release-24.11";
    # nixpkgs-legacy-sup.url = "github:NixOS/nixpkgs/nixos-22.11";

    nixpkgs-fresh.url = "github:NixOS/nixpkgs/nixos-unstable";# for packages that need to be bleeding edge

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    athame-flake = {
      url = "github:simonvpe/athame-flake";
      inputs.nixpkgs.url = "github:NixOS/nixpkgs/2deb07f3ac4eeb5de1c12c4ba2911a2eb1f6ed61";
      #with this specific nixpkgs it should resolve to the same commit the author used, but in a more reliable way than without it.
      #my machine tended to override it such that athame was built with zsh 5.9, rather than the more reliably compatible 5.8.
      #the reason is that the author locked it using local nixpkgs channel that is not available to me, so NixOS just defaults to my own.
    };

    insect-flake = {
      url = "github:ViktorWalter/insect-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sup-flake = {
      url = "github:ViktorWalter/sup-flake";
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak";

    my-scripts-repo = {
      url = "github:ViktorWalter/scripts_and_utils?ref=master";
      flake = false;
    };
    
    klaxalk-scripts-repo = {
      url = "github:klaxalk/linux-setup";
      flake = false;
    };

    ros-overlay.url = "github:lopsided98/nix-ros-overlay/master";

    mrs-overlay = {
      url = "github:ctu-mrs/nix-mrs-overlay";
      inputs.nix-ros-overlay.follows = "ros-overlay";
    };

  };

  outputs = { self, nixpkgs, home-manager, athame-flake, nixpkgs-fresh, insect-flake, sup-flake, nix-flatpak, my-scripts-repo, klaxalk-scripts-repo, ros-overlay, mrs-overlay, ... }:
    let
 	    system = "x86_64-linux";

      fresh-pkgs = nixpkgs-fresh.legacyPackages.${system};
      
      my-scripts-package = nixpkgs.legacyPackages.${system}.runCommand "my-scripts" {} ''
        mkdir -p $out/bin

        find ${my-scripts-repo}/scripts -type f -executable \
          -exec sh -c '
            for script do
              ln -s "$script" "$out/bin/$(basename "$script")"
            done
          ' _ {} +
      '';
      klaxalk-scripts-package = nixpkgs.legacyPackages.${system}.runCommand "klaxalk-scripts" {} ''
        mkdir -p $out/bin

        find ${klaxalk-scripts-repo}/scripts -type f -executable \
          -exec sh -c '
            for script do
              ln -s "$script" "$out/bin/$(basename "$script")"
            done
          ' _ {} +
          # basic MRS shell additions too
          ln -s ${klaxalk-scripts-repo}/appconfig/shell/commons.sh_git \
          $out/bin/mrs_commons.sh
      '';

      ros-pkgs = import ros-overlay.inputs.nixpkgs { #so that ROS doesn't have to build from scratch with my nixpkgs
        inherit system;
        overlays = [
          ros-overlay.overlays.default
          mrs-overlay.overlays.default
          #(import ./overlays/mrs-fixups.nix) # this fixes a dependency issue but forces a system rebuild - may not be worth it
        ];
      };

      mkHost = { hostName, system ? "x86_64-linux" }:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit hostName athame-flake fresh-pkgs insect-flake nix-flatpak my-scripts-package klaxalk-scripts-package ros-overlay ros-pkgs; };
          modules = [
            nix-flatpak.nixosModules.nix-flatpak
            ./overlays/sudo-patch.nix # against CVE-2026-35535
            ./overlays/ros.nix
            ./configuration.nix #generic
            ./hosts/${hostName}/configuration.nix #specific

            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit hostName athame-flake fresh-pkgs self sup-flake; }; 
              home-manager.users.viktor = import ./home/home.nix;
            }

            ({ pkgs, ... }: {
             systemd.tmpfiles.rules = [
             "L+ /bin/bash - - - - ${pkgs.bash}/bin/bash"
             "L+ /usr/bin/perl - - - - ${(pkgs.perl.withPackages (ps: [ ps.Git ]))}/bin/perl"
             ];
             })

          ];
        };
      in {
        nixosConfigurations = {
          viktorPC = mkHost {hostName = "viktorPC"; };
          viktorGPD = mkHost {hostName = "viktorGPD"; };
      };
    };

      
}
