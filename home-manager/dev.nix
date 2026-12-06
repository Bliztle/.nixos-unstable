{ pkgs, ... }:
let
  # Keep GHC and HLS together. HLS's HLint plugin does not support GHC 9.10.
  haskell = pkgs.haskell.packages.ghc912;
in
{
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    enableNushellIntegration = true;
    nix-direnv.enable = true;
  };

  programs.vscode.enable = true;
  programs.codex.enable = true;
  programs.nixvim.plugins.haskell-tools.hlsPackage = haskell.haskell-language-server;

  home.packages = with pkgs; [
    android-studio
    android-tools
    cloudflared

    # MCPs
    playwright-mcp
    context7-mcp
    mcp-nixos
    bubblewrap # Sandbox tool

    # C
    gcc
    libclang
    # C#
    dotnet-sdk_8
    # Haskell
    haskell.ghc
    stack
    cabal-install
    # Java
    # jdk17
    jdk21
    glib
    gtk4
    gtk3-x11
    # Javascript / Typescript
    nodejs
    pnpm
    # Lean
    lean4
    # Nix
    mcp-nixos
    # OCaml - `ocaml` and `merlin` are installed and managed by opam
    # ocaml
    # dune_3
    # opam
    # ocamlPackages.merlin
    # ocamlPackages.utop
    # ocamlPackages.odoc
    # PostgreSQL
    postgresql
    # Prolog
    swi-prolog
    # Rocq. Wrap the compiler and language server
    # together so both can find the matching standard library and OCaml plugins.
    (rocqPackages.rocq-core.withPackages (rocqPkgs: [
      rocqPkgs.stdlib
      rocqPkgs.coq-lsp
    ]))
    # Python
    python3
    uv
    # jupyter
    # Rust
    rustc
    cargo
    rustfmt
    clippy
    evcxr # REPL and Jupyter kernel
    rust-analyzer
    # Swift
    # swift
    usbmuxd
    # Typst
    typst
  ];

  programs.bacon.enable = true;
}
