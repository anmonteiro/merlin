{
  description = "Merlin Nix Flake";

  inputs.flake-utils.url = "github:numtide/flake-utils";
  inputs.nixpkgs.url = "github:nixos/nixpkgs";

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages."${system}";

        ocamlPackages = pkgs.ocaml-ng.ocamlPackages_5_5.overrideScope
          (_: _: {
            inherit (packages) merlin-lib dot-merlin-reader merlin;
          });

        inherit (ocamlPackages) buildDunePackage;

        packages = rec {
          default = merlin;
          merlin-lib = buildDunePackage {
            pname = "merlin-lib";
            version = "dev";
            src = ./.;
            duneVersion = "3";
            propagatedBuildInputs = with ocamlPackages; [ csexp ];
            checkInputs = with ocamlPackages; [ alcotest ];
            doCheck = true;
          };

          ocaml-index = buildDunePackage {
            pname = "ocaml-index";
            version = "dev";
            src = ./.;
            duneVersion = "3";
            buildInputs = [ merlin-lib ];
          };

          dot-merlin-reader = buildDunePackage {
            pname = "dot-merlin-reader";
            version = "dev";
            src = ./.;
            duneVersion = "3";
            propagatedBuildInputs = [ ocamlPackages.findlib ];
            buildInputs = [ merlin-lib ];
            doCheck = true;
          };

          merlin = buildDunePackage {
            pname = "merlin";
            version = "dev";
            src = ./.;
            duneVersion = "3";
            buildInputs = [
              merlin-lib
              dot-merlin-reader
              ocamlPackages.menhirLib
              ocamlPackages.menhirSdk
              ocamlPackages.yojson
            ];
            nativeBuildInputs = [ ocamlPackages.menhir pkgs.jq ];
            nativeCheckInputs = [ dot-merlin-reader ocaml-index ];
            checkInputs = with ocamlPackages; [ alcotest ppxlib ppx_string ppx_let ];
            doCheck = true;
            checkPhase = ''
              runHook preCheck
              export XDG_CACHE_HOME="$TMPDIR/.cache"
              patchShebangs tests/merlin-wrapper
              dune build @check @runtest
              runHook postCheck
            '';
            meta = with pkgs; { mainProgram = "ocamlmerlin"; };
          };
        };
      in {
        inherit packages;

        devShells.default = pkgs.mkShell {
          inputsFrom = pkgs.lib.attrValues packages;
          buildInputs = [ packages.merlin packages.ocaml-index ];
        };
      });
}
