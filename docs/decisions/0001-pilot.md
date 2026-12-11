# Pilot definition

Date: 2026-12-05. This records the initial pilot decision and its assumptions. Later [Distrobox evidence](../evidence/2026-12-05-distrobox.md) validates the Linux flow on one host within the recorded limits; Android was partially exercised on 2026-12-06, as summarized in [todo.md](../todo.md). Neither result establishes general platform support. Versions and upstream platform statements below reflect the documentation read on the decision date.

> **2026-12-10:** the project is now VibeDevBox ([0024](0024-vibedevbox-rename.md)) and `saasdevbox new` became `vibedevbox init PATH` ([0025](0025-one-init-command.md)); data in `~/.saasdevbox/` is still used where it exists. The text below is unchanged.

## Target

| Item | Choice |
| --- | --- |
| Host | x86_64 Linux. First test machine: Omarchy (Arch-based), kernel 7.3.6, 8 threads, 15 GiB RAM |
| Display | Wayland (Hyprland), through the sockets Distrobox shares with the box |
| Engine | Rootless Podman 6.2.1, cgroups v2 |
| Box base | Arch Linux (`base-devel`), packages from a dated snapshot |
| Flutter target | Linux desktop, x64, in generated projects |

Arch Linux is the project's default distribution, by the maintainer's decision on 2026-12-05. The trade-off: Flutter 3.50 [does not list](https://docs.flutter.dev/reference/supported-platforms) Arch as a supported desktop platform (Debian 10 to 13 and Ubuntu 20.04 to 24.04 LTS are), so Flutter on Arch rests only on this project's own checks. Distrobox [lists](https://github.com/89luca89/distrobox/blob/main/docs/compatibility.md) Arch as a container image.

The alternative was Ubuntu 24.04, inside Flutter's supported range; it was built and passed the same pilot script earlier the same day. Revisit if a Flutter failure is traced to Arch, or if a snapshot or Flutter upgrade cannot be made to work.

Generated CI is configured for GitHub's `ubuntu-24.04` runner, not Arch, so it would not exercise the box's system libraries. It has not been verified on GitHub.

Not supported or untested: ARM64, other hosts and display servers, Docker as the box engine, and mobile, web, macOS and Windows Flutter targets.

## Inputs

| Input | Version | Source and verification | Update | Still mutable |
| --- | --- | --- | --- | --- |
| Base image | `archlinux:base-devel@sha256:149aff45a4d11214cf7be8fb6d5ec9ff85403acf1302b0cdd4f733cd58599eee` | Docker Hub, digest | Change digest in `box/Containerfile` | None |
| System packages | Snapshot of 2026-12-04 | Arch Linux Archive, pacman signatures | Change `ARCH_SNAPSHOT` with the digest | Availability of the archive; packages Distrobox installs at first entry |
| Ruby | 4.0.10 | ruby-lang.org source tarball, SHA-256 | Change version and checksum | Nothing beyond the snapshot's compiler and libraries |
| Rails | 8.1.4.1 | RubyGems | Change version | **Transitive gems** until a generated project's `Gemfile.lock` exists |
| Flutter / Dart | 3.50.2 / 3.14.2 | Flutter release archive, SHA-256 | Change version and checksum | **Engine artifacts** fetched by `flutter precache`, **pub packages** until `pubspec.lock` exists |
| PostgreSQL / MariaDB | 18.7 / 13.1.2 | Arch Linux Archive snapshot | New snapshot (a major upgrade needs a data migration) | Client gems until locked |
| JDK, Android tools | 17.0.21, 17093898 | Snapshot; Google download, SHA-256 | Change version and checksum | SDK packages installed by the user |
| AppImage tools | `appimagetool` 1.9.1, runtime 20251108 | GitHub releases, SHA-256 | Change version and checksum | None |
| Proton-GE | GE-Proton11-16 | GitHub release, SHA-256 | Change version and checksum | The Wine prefix in the user's home |
| Distrobox | 1.8.2.6 selected; 1.8.2.5 tested (host) | Host package manager (Arch `extra`) | Host updates | Follows the host |

## End-to-end flow

Synthetic "notes" only. The database is the project's PostgreSQL or MariaDB development database.

| Request | Success | Failure |
| --- | --- | --- |
| `POST /notes` with `{"title": "..."}` | `201`, `{"id": 1, "title": "...", "created_at": "..."}` | Blank, missing or over 200 characters: `422`, `{"errors": ["Title can't be blank"]}` |
| `GET /notes` | `200`, array of notes, oldest first | |

- The API listens on `127.0.0.1:3000`. The client reads `API_URL` (`--dart-define`), defaulting to that address.
- The client shows a visible error when the API cannot be reached or rejects a request, and lets the user retry.
- **Pass:** create a note in the Flutter app, stop and restart the API, reload the app's list, and see the note.
- **Fail:** the note is missing, an error is silent, or a step needs something not in the generated documentation.
- Cleanup: `bin/rails db:schema:load` in the generated API, which recreates the tables and deletes all local example data.

## Databases: PostgreSQL (default) or MariaDB

Maintainer's decision, 2026-12-05, replacing the SQLite choice made earlier that day: projects use PostgreSQL by default, or MySQL with `--database mysql`. One database per project.

- "MySQL" is **MariaDB**, the package Arch ships. It is not identical to Oracle's MySQL, so it does not prove compatibility with a MySQL production server. CI uses `mariadb:11.8` and `postgres:18` images, so the CI MariaDB version differs from the box's.
- Rails uses `postgresql` (`pg`) or `trilogy`.
- Servers run in the box as the user, started by `saasdevbox-db`, on Unix sockets in a private directory only. No TCP port (the box shares the host network) and no password. Anyone who can act as the user has full access; never put real data there.
- Data lives in `~/.saasdevbox/` and outlives both the box and project directories. The generator refuses names whose databases exist.

Alternative: SQLite needs no server and keeps data inside the project, which made it simpler to operate and isolate. Revisit if running servers proves a burden for small projects. Both engines in one application was considered and rejected: nothing says which data would go where.

## Toolchains

| Target | In the box | Status and limits |
| --- | --- | --- |
| Linux desktop | Flutter, clang, CMake, Ninja, GTK | Pilot passes on a virtual display |
| AppImage | `appimagetool` 1.9.1 and a pinned runtime | Built and launched in the box. Built against Arch's glibc, so likely to fail on older distributions; does not bundle GTK |
| Android | JDK 17, command-line tools; `saasdevbox-android-setup` installs the SDK | Initially tested only for refusal; later partial emulator and APK results are in [todo.md](../todo.md). The SDK is not in the image: the user must agree to Google's terms. The generator creates no Android platform yet |
| Windows | Proton-GE 11-16, `saasdevbox-wine` | Runs Windows programs. The Windows Dart SDK compiled and ran a console program. **Flutter Windows desktop builds are not achieved** |

Windows: Flutter [builds Windows apps with Visual Studio's C++ toolchain](https://docs.flutter.dev/platform-integration/windows/setup). Running those build tools under Wine is not supported by Flutter or Microsoft, has its own license terms and was not attempted. The maintainer chose Proton-GE over a Windows CI runner or VM. Wine-GE was also suggested, but [its repository is archived](https://github.com/GloriousEggroll/wine-ge-custom). Revisit with a Windows CI runner when a Windows build is actually needed.

Google's current `sdkmanager` installs without a license prompt and records the license itself; this was observed here, which is why the setup script asks first.

## Environment: Distrobox

| | Distrobox box | Documented native install | Dev container |
| --- | --- | --- | --- |
| Reuse across projects | One box | One host | One configuration per project |
| Recreation | Image recipe plus manifest | Manual, per distribution | Image recipe plus metadata |
| Flutter desktop display | Shares host sockets by default | Direct | Needs explicit configuration |
| Host isolation | Weak: shares host resources | None | Stronger |
| Flutter-supported userland on this host | Depends on the image; Arch is not listed | No (Arch is not listed) | Depends on the image |

Distrobox stays. This is a documentary comparison; nothing was measured. Revisit if display access, file ownership or recreation fails, or if isolation from the host becomes a requirement. **Distrobox is not a security boundary.**

## Generator

- CLI: `saasdevbox new NAME [--dir PARENT] [--database postgresql|mysql]`. The only generated platform is Linux desktop, so there is no platform option yet.
- Implementation: a Ruby script using only the standard library, which the box already provides.
- Distribution: as source. The repository ships the box description and the generator, never a built image; each user builds locally, which copies the generator into the image and puts it on `PATH`. Updating means pulling the repository and rebuilding. Since 2026-12-06 `box/saasdevbox-host` wraps these steps and adds `doctor`, `run`, `new`, a settings file and an optional extra Containerfile (tested with stub `podman` and `distrobox` only), and `packaging/arch/PKGBUILD` installs it on Arch (built, not installed). Still no image is published.
- Layout of a generated project: `api/` (Rails), `app/` (Flutter), `README.md`, `AGENTS.md` and `CLAUDE.md` at the root.
- Names: `^[a-z][a-z0-9_]*$`, at most 50 characters, excluding names that Dart or Rails reserve.
- Approach: a thin wrapper that runs `rails new --api` and `flutter create`, then overlays a few files.

Alternatives: Rails application templates cover only the Rails half, so a wrapper would still be needed for Flutter. A template repository avoids code but freezes both frameworks' generated files, which then have to be maintained by hand. Revisit if the overlay starts editing generated files in fragile ways.

## Open

Graphical apps, file ownership and `127.0.0.1` networking were checked on the test host; see the [Distrobox evidence](../evidence/2026-12-05-distrobox.md). The box has its own home.

- How to update previously generated projects.
- How agent skills are routed in generated projects.
