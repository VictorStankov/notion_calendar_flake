# Notion Calendar for NixOS

Nix package for [Notion Calendar](https://www.notion.com/product/calendar)
(formerly Cron), version 1.144.0.

Notion only ships Notion Calendar for macOS and Windows. The Windows build is a
plain Electron app with no native modules, so this flake takes `app.asar` from
the official Windows installer and runs it on nixpkgs' `electron_44`.

## Patches

`package.nix` patches the minified main-process bundle so that:

- the single-instance lock and `cron://` deep links (used by the sign-in flow)
  work on Linux; upstream only wires them up for `win32`
- the built-in updater always reports "no update"; updates come from bumping
  this flake

Each patch uses `substituteInPlace --replace-fail`, so after a version bump the
build fails if a patched snippet changed.

## Usage

Add the flake as an input:

```nix
inputs.notion-calendar = {
  url = "github:VictorStankov/notion_calendar_flake";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Then install the package:

```nix
{ inputs, pkgs, lib, ... }:
{
  environment.systemPackages = [
    inputs.notion-calendar.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "notion-calendar";
}
```

Or use `overlays.default`, which adds `pkgs.notion-calendar`.

To try it without installing:

```sh
NIXPKGS_ALLOW_UNFREE=1 nix run github:VictorStankov/notion_calendar_flake --impure
```

## Updating

`https://www.notion.so/calendar/desktop/windows/download` redirects to the
latest installer. Update `version` and `hash` in `package.nix`.
