# package.nix

A Nix flake utility that automatically parses `package.json` scripts and makes them available as shell commands in your development environment. Transform your npm/yarn/pnpm scripts into first-class Nix devShell commands with automatic description generation and nice formatting.

## ✨ Features

- 🔍 **Automatic Discovery**: Scans `package.json` and extracts all scripts
- 📝 **Smart Descriptions**: Converts script names like `test:watch` → `Test Watch`
- 🚀 **Shell Integration**: Each script becomes a directly callable command
- 🛠️ **Runtime Dependencies**: Scripts have access to Node.js, npm, yarn, and pnpm
- 🔄 **Graceful Fallback**: Works seamlessly even without `package.json`
- 🌍 **Cross-Platform**: Supports all major Nix platforms
- 📊 **Built-in Utilities**: Includes `scripts-help` and `scripts-list` commands

## 🚀 Quick Start

### Using as a Flake Input

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    package-nix.url = "github:conneroisu/package.nix";
  };

  outputs = { nixpkgs, package-nix, ... }: {
    devShells.default = nixpkgs.legacyPackages.x86_64-linux.mkShell {
      shellHook = package-nix.lib.x86_64-linux.mkShellHook {
        packageJsonPath = ./package.json;
      };
    };
  };
}
```

### Using as a Template

```bash
# Clone and use directly
git clone https://github.com/conneroisu/package.nix.git
cd package.nix
nix develop

# Or use as a flake template
nix flake init -t github:conneroisu/package.nix
nix develop
```

## 📋 Usage

### Using the Default DevShell

The easiest way is to use the provided default devShell:

```bash
# Enter the development shell
nix develop github:conneroisu/package.nix

# View all available scripts with descriptions
scripts-help

# View raw script commands
scripts-list

# Run any script directly (no need for npm run)
start
dev
build
test
lint
```

### Using mkShellHook in Custom Shells

When using `mkShellHook` in your own shells, scripts are displayed when entering the shell, but individual script commands are not automatically available. To get script commands, use the default devShell or manually add the script packages.

## 🎯 Example

Given this `package.json`:

```json
{
  "name": "my-project",
  "scripts": {
    "start": "node server.js",
    "dev": "nodemon server.js",
    "build": "webpack --mode production",
    "test": "jest",
    "test:watch": "jest --watch",
    "lint": "eslint src/",
    "lint:fix": "eslint src/ --fix",
    "type-check": "tsc --noEmit"
  }
}
```

Running `scripts-help` will show:

```
Available package.json scripts:
================================
  build: Build
  dev: Dev
  lint: Lint
  lint:fix: Lint Fix
  start: Start
  test: Test
  test:watch: Test Watch
  type-check: Type Check
```

Each script becomes a callable command:

```bash
# Instead of: npm run dev
dev

# Instead of: npm run test:watch  
test:watch

# Instead of: npm run lint:fix
lint:fix
```

## 🔧 Advanced Usage

### Custom Integration

You can integrate package.nix into your existing flake:

```nix
{
  description = "My awesome project";
  
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    package-nix.url = "github:conneroisu/package.nix";
  };

  outputs = { self, nixpkgs, package-nix, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          # Your existing packages
          nodejs
          python3
        ];
        
        shellHook = package-nix.lib.${system}.mkShellHook {
          packageJsonPath = ./package.json;
        } + ''
          echo "🚀 Development environment ready!"
        '';
      };
    };
}
```

### Multiple Package.json Files

For monorepos or projects with multiple `package.json` files, you can combine shell hooks:

```nix
{
  outputs = { nixpkgs, package-nix, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      devShells.${system}.default = pkgs.mkShell {
        shellHook = ''
          echo "Frontend scripts:"
          ${package-nix.lib.${system}.mkShellHook { packageJsonPath = ./frontend/package.json; }}
          echo ""
          echo "Backend scripts:"
          ${package-nix.lib.${system}.mkShellHook { packageJsonPath = ./backend/package.json; }}
        '';
      };
    };
}
```

## 🛠️ Built-in Utilities

### `scripts-help`
Displays all available package.json scripts with auto-generated descriptions:

```bash
$ scripts-help
Available package.json scripts:
================================
  build: Build
  dev: Dev
  lint: Lint
  start: Start
  test: Test
```

### `scripts-list`
Shows raw script commands exactly as defined in package.json:

```bash
$ scripts-list
build: webpack --mode production
dev: nodemon server.js
lint: eslint src/
start: node server.js
test: jest
```

## 🎨 Description Generation

package.nix automatically generates human-readable descriptions from script names:

| Script Name | Generated Description |
|-------------|----------------------|
| `start` | Start |
| `dev` | Dev |
| `build` | Build |
| `test:watch` | Test Watch |
| `lint:fix` | Lint Fix |
| `type-check` | Type Check |
| `db:migrate` | Db Migrate |
| `build-storybook` | Build Storybook |

The algorithm converts:
- Kebab-case (`build-storybook`) → `Build Storybook`
- Snake_case (`db_migrate`) → `Db Migrate`  
- Colon notation (`test:watch`) → `Test Watch`

## 🏗️ How It Works

1. **Parse**: Reads `package.json` and extracts the `scripts` section using Nix's built-in JSON parser
2. **Transform**: Converts script names into human-readable descriptions
3. **Package**: Wraps each script in a `writeShellApplication` with Node.js dependencies
4. **Integrate**: Makes all scripts available as commands in the devShell

## 📦 Dependencies

The following packages are automatically included in your devShell:

### Core Dependencies
- `bash` - Shell script execution
- `jq` - JSON parsing for utility commands
- `nodejs` - Node.js runtime
- `npm` - npm package manager

### Optional Dependencies
- `yarn` - Yarn package manager
- `pnpm` - pnpm package manager

### Development Tools
- `alejandra` - Nix code formatter
- `nixd` - Nix language server
- `statix` - Nix linter
- `deadnix` - Dead code elimination

## 🌍 Platform Support

package.nix supports all major Nix platforms:

- ✅ `x86_64-linux` (Intel/AMD Linux)
- ✅ `aarch64-linux` (ARM64 Linux)
- ✅ `x86_64-darwin` (Intel macOS)
- ✅ `aarch64-darwin` (Apple Silicon macOS)

## 🔧 Troubleshooting

### Scripts not found

If `scripts-help` shows "No scripts found in package.json":

1. Ensure `package.json` exists in your project root
2. Make sure `package.json` is tracked by Git: `git add package.json`
3. Verify the `scripts` section exists in your `package.json`

### Command not found errors

If a script command fails with "command not found":

1. The script may reference tools not installed in the Nix environment
2. Add missing dependencies to your flake's `packages` list
3. Use `nix-shell -p <package>` to test individual packages

### Example: Adding missing dependencies

```nix
devShells.default = pkgs.mkShell {
  packages = with pkgs; [
    # Core package.nix utilities
    nodejs
    jq
    
    # Add your project's dependencies
    jest           # for test scripts
    eslint         # for lint scripts
    webpack        # for build scripts
    typescript     # for type-check scripts
  ] ++ builtins.attrValues scriptPackages;
};
```

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Development Setup

```bash
git clone https://github.com/conneroisu/package.nix.git
cd package.nix
nix develop
```

### Running Tests

```bash
# Check flake validity
nix flake check

# Test with example package.json
scripts-help
scripts-list

# Format code
nix fmt
```

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Built with [Nix](https://nixos.org/) and the [Nix ecosystem](https://github.com/NixOS/nixpkgs)
- Inspired by the need for better package.json integration in Nix development environments
- Thanks to the Nix community for the amazing tooling and ecosystem

---

<div align="center">
  <strong>🚀 Transform your package.json scripts into powerful Nix devShell commands!</strong>
</div>
