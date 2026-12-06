# The development box

This repository distributes the **description** of the box (`Containerfile`, `distrobox.ini` and scripts), not an image. No image is published to a registry: you build it on your own machine and can change it before building.

Inputs, versions and limits are in the [pilot definition](../Docs/decisions/0001-pilot.md). Only an x86_64 host is covered.

## Host prerequisites

- Rootless Podman (tested input: 6.2.1)
- [Distrobox](https://distrobox.it) (tested: 1.8.2.5), from your distribution: on Arch, `sudo pacman -S distrobox`
- A graphical session for the Flutter desktop client
- Network access and at least 15 GB of free disk space (the image is about 8.6 GB)

## Install and enter

`saasdevbox-host` checks the host (x86_64, Podman, Distrobox, 15 GB free), builds the image locally and creates the box. The build takes a while and still downloads the packages and tools the Containerfile lists.

On Arch Linux, including Omarchy, install the package. It is built from the repository's default branch and is not published to the AUR:

```sh
git clone https://github.com/KitsuneSemCalda/saasdevbox.git && cd saasdevbox/packaging/arch
makepkg -si      # installs saasdevbox-host, podman and distrobox
saasdevbox-host setup
saasdevbox-host enter
```

Without the package, run the same script from a clone: `box/saasdevbox-host setup`. `update` rebuilds and recreates the box, keeping the previous image as `saasdevbox:previous`. `remove` deletes the box and image but keeps the box home and its databases. Tested with stub `podman` and `distrobox` only (`test/host_test.sh`); the script has not yet driven a real build. The package was built and its file layout checked, but not installed.

The manual steps it runs, from the repository root:

```sh
podman build -t saasdevbox -f box/Containerfile .
distrobox assemble create --file box/distrobox.ini
distrobox enter saasdevbox
```

Inside, check the tools:

```sh
ruby --version && rails --version && flutter --version
postgres --version && mariadbd --version
flutter doctor
command -v saasdevbox
```

`flutter doctor` is expected to warn about Android and browser toolchains, which the box does not include.

## Create a project

```sh
saasdevbox --version
saasdevbox new shop --dir ~/Projects                    # PostgreSQL
saasdevbox new blog --dir ~/Projects --database mysql   # MariaDB
```

The generator runs `rails new` and `flutter create`, which need network access, adds the example and runs `git init` without committing. It prints one line per step and keeps the full command output in a log under the temporary directory, whose path it prints; `--verbose` shows the output as it happens, and `saasdevbox --help` lists the naming rules.

It refuses a destination or a database name that already exists. It claims a project's three databases by creating them, so two concurrent runs cannot share one. If a step fails or you interrupt it, it prints the log and removes the directory and the databases it created, and nothing else; fix the cause and run it again. If it is killed outright, delete the incomplete directory and databases yourself. Gems already downloaded stay in your `GEM_HOME`.

Then start the project:

```sh
cd ~/Projects/shop
script/dev      # database, API and app
```

## Databases

```sh
saasdevbox-db start postgresql     # or mysql (MariaDB); also stop, status
saasdevbox-db create postgresql scratch          # fails if it exists
saasdevbox-db drop postgresql shop_development   # deletes that database
```

Servers listen on Unix sockets in `~/.saasdevbox/run` only, without passwords. Their data is in `~/.saasdevbox/` inside the box's home and **survives box recreation**. Before moving to a snapshot with a new major version, dump your data: the server will not open an older data directory.

## Other targets

- **AppImage:** `script/appimage` in a generated project. Expect it not to run on distributions older than the box's libraries.
- **Android:** `saasdevbox-android-setup` (in a terminal) shows Google's terms and installs the SDK only if you type `accept`. Add `--emulator` to also install the emulator and a system image (override with `ANDROID_SYSTEM_IMAGE`). Tested only up to the question: refusal and non-interactive runs install nothing; the install path and the default image are unverified. Generated projects have no Android platform; add it with `flutter create --platforms=android .` in `app/`.
- **Windows:** `saasdevbox-wine program.exe` runs Windows programs with Proton-GE. Building a Flutter Windows app here does not work and is not set up.

## Files and persistence

| Path | Shared with the host | Survives box removal |
| --- | --- | --- |
| Your host home, same path | Yes, read and write | Yes |
| `~/.local/share/saasdevbox/home` (the box's `$HOME`: caches, configuration, databases) | Yes | Yes |
| Host `/tmp`, `/dev`, `/run/user/UID`; host root at `/run/host` | Yes | Yes (host files) |
| `/opt`, `/usr` and the rest of the box filesystem | No | **No** |

Keep projects under your host home. The container runs privileged on the host network, and also shares the display: **the box is not a security boundary**. Nothing in the image or templates should contain credentials or real customer data.

Your gems go to `$HOME/.gems/ruby-4.0`, which persists with the box's home. The Flutter SDK in `/opt/flutter` is writable inside the box, because Flutter writes into it; changes there are lost on recreation.

## Update or recreate

The box is Arch Linux, with packages taken from one dated Arch Linux Archive snapshot. To update system packages, change `ARCH_SNAPSHOT` and the base image digest together; to update a tool, change its version and checksum; generator changes only need a rebuild. Running `pacman -Syu` inside the box has no effect beyond the snapshot. Then:

```sh
podman build -t saasdevbox -f box/Containerfile .
distrobox rm saasdevbox   # keeps the box home; do not pass --rm-home
distrobox assemble create --file box/distrobox.ini
```

After recreating, run `bundle install` and `flutter pub get` in each project (`gem pristine --all` if a native gem no longer loads). A rebuild is not bit-for-bit reproducible: transitive gems and the archive's availability can change. If a rebuild fails or misbehaves, keep the previous image under another tag (`podman tag saasdevbox saasdevbox:previous`, before building) and point `distrobox.ini` at it.

## Remove

```sh
distrobox rm saasdevbox
podman rmi saasdevbox
rm -r ~/.local/share/saasdevbox/home   # caches, configuration AND ALL DATABASES
```
