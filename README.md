# exDesktop-nix

## Cache

https://exdesktop-nix.cachix.org

```nix
nix.settings = {
  substituters = [ "https://exdesktop-nix.cachix.org" ];
  trusted-public-keys = [ "exdesktop-nix.cachix.org-1:exba0YscrHfwNMaKsjbnlum0V9Yi2XrAvLG4uja+VRE=" ];
};
```

## Usage

```bash
nix build github:ArisoN-ext/exDesktop-nix
nix run github:ArisoN-ext/exDesktop-nix
```

```nix
inputs.exDesktop-nix.url = "github:ArisoN-ext/exDesktop-nix";
```

## Develop shell

```
nix develop github:ArisoN-ext/exDesktop-nix
```
