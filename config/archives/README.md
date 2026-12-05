# No extra APT archives

This directory is deliberately empty except for this README.

Aaykra uses only the official Debian trixie archives:

- `main`
- `contrib`
- `non-free`
- `non-free-firmware`

They are configured in `config/auto/config`, which is the only file allowed to
hold `lb config` flags. `scripts/verify-packages.sh` checks package names
against those indexes, and `scripts/validate.sh` fails if an archive list file
appears here.

The reasons are deliberate:

1. **Reproducibility.** A duplicate `config/archives/*.list.chroot` would
   compete with the mirror and snapshot URLs selected by `auto/config`.
2. **Security.** A drive-by repository can replace any package in the image.
   Adding one requires a design review, a licence review, and a documented
   reason, not a file drop.
3. **Installer integrity.** Calamares must never enable a third-party APT
   source in the installed system.
4. **Flathub is not APT.** Flatpak applications come from the Flathub remote
   configured by a later hook. They do not enter this directory.

The build host may temporarily enable the same official Debian components to
run `apt-cache` verification. That source file stays in the disposable CI
container and is never copied into the ISO or installed system.
