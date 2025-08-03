/**
# package.nix

A Nix flake utility that parses `package.json` scripts and makes them available
as shell commands in development environments. Provides a clean `lib.mkShellHook`
function that generates shell hooks displaying available scripts with descriptions.

## Key Features
- 🔍 Automatic package.json script discovery
- 📝 Smart script name → description conversion
- 🚀 Clean shell hook integration
- 🌍 Cross-platform support (Linux, macOS, x86_64, ARM64)

## Usage
```nix
{
  inputs.package-nix.url = "github:conneroisu/package.nix";

  outputs = { nixpkgs, package-nix, ... }: {
    devShells.default = nixpkgs.legacyPackages.x86_64-linux.mkShell {
      shellHook = package-nix.lib.x86_64-linux.mkShellHook {
        packageJsonPath = ./package.json;
      };
    };
  };
}
```

## Outputs
- `devShells.default`: Complete development shell with script commands
- `lib.mkShellHook`: Function to generate shell hooks for custom shells
- `lib.parsePackageJsonScripts`: Low-level parsing function
*/
{
  description = "Package.json script utility for Nix development shells";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";
  };
  outputs = {
    nixpkgs,
    treefmt-nix,
    ...
  }: let
    supportedSystems = [
      "x86_64-linux"
      "x86_64-darwin"
      "aarch64-linux"
      "aarch64-darwin"
    ];
    forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

    perSystem = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
      };

      # Function to parse package.json scripts
      parsePackageJsonScripts = packageJsonPath: let
        packageJson = builtins.fromJSON (builtins.readFile packageJsonPath);
        scripts = packageJson.scripts or {};

        # Function to generate description from script name
        generateDescription = name: let
          # Convert kebab-case and snake_case to words
          words = pkgs.lib.splitString "-" (pkgs.lib.replaceStrings ["_" ":"] ["-" "-"] name);
          cleanWords = builtins.filter (x: x != "") words;
          capitalizeFirst = word: let
            firstChar = builtins.substring 0 1 word;
            restChars = builtins.substring 1 (-1) word;
          in
            (pkgs.lib.toUpper firstChar) + restChars;
        in
          builtins.concatStringsSep " " (map capitalizeFirst cleanWords);

        # Convert script entries into our format
        formatScripts =
          pkgs.lib.mapAttrs (name: command: {
            exec = command;
            description = generateDescription name;
            deps = [pkgs.nodejs pkgs.nodePackages.npm];
          })
          scripts;
      in
        formatScripts;

      # Parse scripts from package.json if it exists
      scripts = let
        tryParsePackageJson = builtins.tryEval (parsePackageJsonScripts ./package.json);
      in
        if tryParsePackageJson.success
        then tryParsePackageJson.value
        else {};

      # Add utility scripts
      utilityScripts = {
        scripts-help = {
          exec = ''
            echo "Available package.json scripts:"
            echo "================================"
            ${pkgs.lib.concatStringsSep "\n" (pkgs.lib.mapAttrsToList (
                name: script: ''echo "  ${name}: ${script.description}"''
              )
              scripts)}
            ${
              if scripts == {}
              then ''echo "  No scripts found in package.json"''
              else ""
            }
          '';
          description = "Show available package.json scripts";
          deps = [];
        };
        scripts-list = {
          exec = ''
            if [ -f package.json ]; then
              ${pkgs.jq}/bin/jq -r '.scripts | to_entries[] | "\(.key): \(.value)"' package.json
            else
              echo "No package.json found"
            fi
          '';
          description = "List raw package.json scripts";
          deps = [pkgs.jq];
        };
      };

      allScripts = scripts // utilityScripts;

      scriptPackages =
        pkgs.lib.mapAttrs
        (
          name: script:
            pkgs.writeShellApplication {
              inherit name;
              text = script.exec;
              runtimeInputs = script.deps or [];
            }
        )
        allScripts;
    in {
      devShell = pkgs.mkShell {
        name = "dev";

        # Available packages on https://search.nixos.org/packages
        packages = with pkgs;
          [
            # Nix tooling
            alejandra
            nixd
            statix
            deadnix

            # Core utilities for package.json parsing
            bash
            jq
            nodejs
            nodePackages.npm

            # Optional but useful for JS/TS projects
            nodePackages.yarn
            nodePackages.pnpm
          ]
          ++ builtins.attrValues scriptPackages;

        shellHook = ''
          export REPO_ROOT=$(git rev-parse --show-toplevel)
        '';
      };
    });
  in {
    devShells = forAllSystems (system: {
      default = perSystem.${system}.devShell;
    });

    lib = forAllSystems (system: let
      pkgs = import nixpkgs {inherit system;};

      # Function to parse package.json scripts
      parsePackageJsonScripts = packageJsonPath: let
        packageJson = builtins.fromJSON (builtins.readFile packageJsonPath);
        scripts = packageJson.scripts or {};

        # Function to generate description from script name
        generateDescription = name: let
          words = pkgs.lib.splitString "-" (pkgs.lib.replaceStrings ["_" ":"] ["-" "-"] name);
          cleanWords = builtins.filter (x: x != "") words;
          capitalizeFirst = word: let
            firstChar = builtins.substring 0 1 word;
            restChars = builtins.substring 1 (-1) word;
          in
            (pkgs.lib.toUpper firstChar) + restChars;
        in
          builtins.concatStringsSep " " (map capitalizeFirst cleanWords);
      in
        pkgs.lib.mapAttrs (name: command: {
          inherit name command;
          description = generateDescription name;
        })
        scripts;
    in rec {
      # Export the parsing function for advanced usage
      inherit parsePackageJsonScripts;

      # Generate a shell hook that displays available package.json scripts
      mkShellHook = {packageJsonPath ? ./package.json}: let
        # Try to parse scripts, fallback to empty if not found
        scripts = let
          tryParsePackageJson = builtins.tryEval (parsePackageJsonScripts packageJsonPath);
        in
          if tryParsePackageJson.success
          then tryParsePackageJson.value
          else {};

        # Generate the hook string
        scriptLines =
          pkgs.lib.mapAttrsToList (
            name: script: "echo \"  ${name}: ${script.description}\""
          )
          scripts;

        hookScript =
          if scripts == {}
          then ''
            echo "📦 package.nix: No package.json scripts found"
          ''
          else ''
            echo "📦 Available package.json scripts:"
            echo "================================"
            ${pkgs.lib.concatStringsSep "\n  " scriptLines}
            echo ""
            echo "💡 Use 'scripts-help' to see this list again"
            echo "💡 Use 'scripts-list' to see raw commands"
          '';
      in
        hookScript;
    });

    formatter = forAllSystems (
      system:
        treefmt-nix.lib.mkWrapper (import nixpkgs {inherit system;}) {
          projectRootFile = "flake.nix";
          programs.alejandra.enable = true;
        }
    );
  };
}
