# Proton-CLI

Run Windows games and programs with Proton from the terminal, without opening
Steam first. Steam is great. It is also a lot of window for a single `.exe`.

Status: early development. Commands and file layout may change, and the
prefixes may judge you for it.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/Lh29007/ProtonCLI/main/install.sh -o install.sh
sudo sh install.sh
```

Or from a clone:

```sh
git clone https://github.com/Lh29007/ProtonCLI.git
cd ProtonCLI
sudo sh install.sh
```

The installer puts `proton-cli` in `/usr/local/bin`. Then check that it works:

```sh
proton-cli version
proton-cli doctor
```

## Use

Get the latest GE-Proton:

```sh
proton-cli install
```

Run something:

```sh
proton-cli run "/path/to/game.exe"
proton-cli run "/path/to/setup.exe" /S
```

Everything else:

```sh
proton-cli update               # update GE-Proton
proton-cli list                 # installed runtimes and prefixes
proton-cli remove <runtime>     # remove a runtime
proton-cli prefix <name>        # create a prefix
proton-cli doctor               # check the system
proton-cli version              # print the version
proton-cli uninstall            # remove everything (asks for sudo)
proton-cli help                 # print the usage
```

## How it works

Each program gets its own Wine prefix, named after the executable without its
extension. So `game.exe` lives in `prefixes/game`, and its settings never
leak into the next game. Good manners for Windows software.

Output goes to a log file, which is printed when the program exits. For
`game.exe` that is `logs/game.log`. `run` waits until the program closes, so
it is a good idea to keep the terminal open.

## Where things live

| Path | What is there |
| --- | --- |
| `~/.local/share/proton-cli/runtimes/` | Proton runtimes |
| `~/.local/share/proton-cli/prefixes/` | one Wine prefix per program |
| `~/.local/share/proton-cli/cache/` | release metadata |
| `~/.local/share/proton-cli/logs/` | one log per program |
| `~/.config/proton-cli/` | created on first run, not used yet |

`proton-cli doctor` prints the same paths for your machine.

## Requirements

- Linux on x86_64 or aarch64
- `curl`, `tar`, `gzip`, `file` and `git`. `doctor` checks them, so it will tell you.
- Graphics drivers that handle what the game asks for. Vulkan helps for DirectX games.

## Known limitations

- Runtime downloads are checked for a valid archive, not a checksum or signature.
- You cannot delete or reset a prefix from the CLI yet. Do it by hand for now.
- `run` uses the first runtime it finds. Picking one per program is planned.

## Planned

- Steam game detection, so you do not have to type paths
- A runtime per program
- Prefix reset and deletion
- protontricks or umu integration

## License

MIT. See [LICENSE](LICENSE).

Proton-CLI is an independent community project. Valve did not write it, approve
it, or hear about it before it existed.
