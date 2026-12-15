# Copilot instructions

## Build and validation

Run commands from the repository root:

```sh
nix flake check
nix build .#nixosConfigurations.myNixos.config.system.build.toplevel
sudo nixos-rebuild test --flake .#myNixos
sudo nixos-rebuild switch --flake .#myNixos
```

`nix flake check` and the NixOS build validate the flake/configuration; `nixos-rebuild test` activates the configuration without making it the default boot entry, while `switch` applies it as the active system. This repository does not define a separate test suite, per-test selector, or lint target.

## Architecture

- `flake.nix` pins the inputs and exports the `x86_64-linux` NixOS host `myNixos`. The host starts at `nixos/configuration.nix`, which composes system, service, package, and other feature modules under `nixos/modules/`.
- Home Manager is enabled from the NixOS configuration and loads the repository-root `home.nix`. That file composes user-level modules and external Home Manager modules; keep system-wide options in NixOS modules and per-user options in Home Manager modules.
- Packages normally come from unstable `pkgs`; `pkgsStable` is separately imported and passed to the NixOS configuration for packages that need the stable channel. External flake modules and packages are accessed through the `inputs` argument.
- The Quickshell entry point is `.config/quickshell/shell.qml`. It composes UI modules; modules use widgets for reusable visual components and singleton services for shared state and behavior. `Services/qmldir` registers those singletons. `Theme.qml` owns shared theme tokens, while services handle operations, persistence, and IPC used by the UI.

## Conventions

- Keep Nix changes declarative: add or adjust focused modules and compose them through the relevant `imports` list. Follow the existing module argument pattern (`{ pkgs, ... }`, adding `inputs`, `config`, or other arguments only when needed).
- Use the existing flake input rather than introducing a second source for a dependency. Choose `pkgsStable` only when a package needs the stable package set; otherwise use `pkgs`.
- In Quickshell, keep reusable interface pieces in `Widgets/`, window or feature composition in `Modules/`, and shared state or side effects in `Services/`. Import services through the existing `qmldir` module and use `Theme` tokens for shared styling.
- Keep stateful Quickshell behavior in the singleton service API and have UI components bind to its properties or call its functions. Follow existing service patterns for `Quickshell.Io` processes, file persistence, and `IpcHandler` endpoints.
