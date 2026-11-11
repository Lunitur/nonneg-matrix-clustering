{
  description = "Nenegativna matrična faktorizacija: Julia i Jupyter";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }: {
    devShells = nixpkgs.lib.genAttrs
      [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ]
      (system:
        let
          pkgs = import nixpkgs { inherit system; };
          jupyter = pkgs.python3.withPackages (ps: [ ps.notebook ps.nbconvert ]);
        in {
          default = pkgs.mkShell {
            packages = [ pkgs.julia-bin jupyter ];
            JULIA_PROJECT = "@.";
            JUPYTER = "${jupyter}/bin/jupyter";
            IJULIA_NODEFAULTKERNEL = "1";
            shellHook = ''
              julia --project=. scripts/install_kernel.jl
            '';
          };
        });
  };
}
