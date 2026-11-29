# Proton-CLI

Proton-CLI runs Windows programs and games with Proton (GE-Proton) from the
command line, without the Steam client.

Status: early development. Commands and file layout may change.

## Installation

Download the installer, then run it with sudo. It installs `proton-cli` to
`/usr/local/bin`.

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

Check the installation:

```sh
proton-cli version
proton-cli doctor
```

## Usage

Install the latest GE-Proton runtime:

```sh
proton-cli install
```

Run a Windows program:

```sh
proton-cli run "/path/to/game.exe"
proton-cli run "/path/to/setup.exe" /S
```

Other commands:

```sh
proton-cli update               # update GE-Proton
proton-cli list                 # list installed runtimes and prefixes
proton-cli remove <runtime>     # remove a runtime
proton-cli prefix <name>        # create a prefix
proton-cli doctor               # check the system
proton-cli version              # show the version
proton-cli uninstall            # remove proton-cli and its data (uses sudo)
proton-cli help                 # show the usage
```

## How it works

- `run` names the prefix after the executable, without its extension. For
  `game.exe`, the prefix is `~/.local/share/proton-cli/prefixes/game`.
- Each game has its own Wine prefix, so Windows settings do not mix between games.
- Program output is written to a log file, which is printed when the program exits.
  The log for `game.exe` is `~/.local/share/proton-cli/logs/game.log`.
- `run` waits until the program exits.

## Files

| Path | Content |
| --- | --- |
| `~/.local/share/proton-cli/runtimes/` | installed Proton runtimes |
| `~/.local/share/proton-cli/prefixes/` | one Wine prefix per program |
| `~/.local/share/proton-cli/cache/` | downloaded release metadata |
| `~/.local/share/proton-cli/logs/` | one log per program |
| `~/.config/proton-cli/` | created on first run; not used yet |

`proton-cli doctor` prints these paths for your system.

## Requirements

- Linux on x86_64 or aarch64
- `curl`, `tar`, `gzip`, `file` and `git` (checked by `doctor`)
- Graphics drivers that support what the program needs (Vulkan for DirectX translation)

## Limitations

- The runtime archive is checked for a valid format, but not for a checksum or signature.
- Prefixes cannot yet be deleted or reset through the CLI.
- Only one runtime is used at a time: `run` picks the first runtime found.

## Planned

- Steam game detection
- Choosing a runtime per program
- Prefix reset and deletion
- Integration with protontricks or umu

## License

MIT. See [LICENSE](LICENSE).

Proton-CLI is an independent community project. It is not affiliated with or
endorsed by Valve Corporation.
