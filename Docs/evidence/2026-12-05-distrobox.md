# Distrobox flow and generator changes, 2026-12-05

Follows the [container pilot](2026-12-05-container-pilot.md), whose "no Distrobox, no real desktop" limits this run addresses for one host. One run of each step; timings are single observations with uncontrolled network speed.

Host: x86_64 Omarchy, kernel 7.3.6, 8 threads, 15 GiB RAM, Wayland (Hyprland), rootless Podman 6.2.1, **Distrobox 1.8.2.5** (the pilot definition had selected 1.8.2.6).

## Box

Starting with no box and no box home, with the image already built:

```sh
distrobox assemble create --file box/distrobox.ini   # 11 s
distrobox enter saasdevbox                           # first entry, 27 s
```

| What | Result |
| --- | --- |
| Tools | Ruby 4.0.10, Rails 8.1.4.1, Flutter 3.50.2, PostgreSQL 18.7, MariaDB 13.1.2, git 2.56.1, `saasdevbox 0.1.0` on `PATH` |
| `flutter doctor` | Linux toolchain and device pass; Android SDK and Chrome reported missing, as expected |
| Environment | `WAYLAND_DISPLAY` and `DISPLAY` forwarded; no host database or Ruby variables |
| Container | Privileged, host network |
| Mounts | Host home at the same path (read and write), box home inside it, host `/tmp`, `/dev` and `/run/user/1000`, host root at `/run/host` |
| Ownership | Files created in the box belong to the host user and group (uid 1000) |
| Disk | Box home 136 MB after first entry, 516 MB after generating and building; container layer 458 MB; one built project 830 MB |

## Project flow

In a directory under the host home whose path contained a space:

- `saasdevbox new` with cold caches: 55 s. `bin/rails test` (3) and `flutter test` (9) passed.
- `script/e2e` on the real Wayland session passed in 51 s.
- `script/dev`: the app opened a native Wayland window on the host compositor (`xwayland: False`, mapped); a note was posted from the host to `127.0.0.1:3000`; ending the app process stopped the API and the database server the script had started. The window was ended with `SIGTERM`, not closed through the compositor, and nobody typed into the app by hand.
- A second `script/dev` with a server already running left it running.
- A MariaDB project was also generated; its app was not run in the box.

## Recreation

`distrobox rm --force saasdevbox`, then create and enter again: 40 s, new container. The box home was kept (`distrobox rm` deletes a custom home only with `--rm-home`). The project, its files and the note created before removal were still there, and `script/dev` ran without manual recovery. `bin/rails db:schema:load` then emptied the example data.

## Rebuild and drift

`podman build --no-cache -t saasdevbox:rebuild -f box/Containerfile .` from the recorded inputs took 528 s and gave an 8.6 GB image. Its `pacman -Q`, `gem list --local` and Flutter, engine and Dart versions (431 lines) were **identical** to the first image's. This was the same day on the same host with the same snapshot: it does not show that the archive and downloads will stay available, or that files are bit-for-bit equal. Transitive gems of Rails can resolve differently later. Recovery is to keep the previous image under another tag, as in the [box README](../../box/README.md#update-or-recreate).

## Generator changes

Verified with the rebuilt image: 15 CLI tests, then `test/pilot.sh` for both databases (472 s).

| Change | Evidence |
| --- | --- |
| Databases are claimed by creating them | Same-name concurrent generation: one winner per database engine in the pilot, and 10 rounds with stand-in tools. Recording a database before its creation succeeded (deliberate defect) failed 4 tests |
| Note structure and field types are checked | 9 Flutter tests, including malformed list entries, a non-list and a malformed created note |
| One line per step, log file, `--verbose`, help, next steps | CLI tests; a real MariaDB start failure printed its cause and the log path |
| Interrupt removes what the run created | CLI test with a stand-in `rails` sending `SIGINT` |
| `script/dev`, `git init`, no framework READMEs | Pilot: server stopped only if `script/dev` started it; no key, log, database or build output left unignored |

Limits and observations:

- A run killed outright can leave databases behind; they must be dropped by hand.
- `script/dev` tracks other `script/dev` users of a server, not manually started APIs.
- If the app is ended before `flutter run` has attached to it, `flutter run` keeps retrying until interrupted.
- MariaDB failed to start (error 122, quota) with its home on this host's `/tmp` tmpfs. With the home on disk it passed.
- GitHub workflows have still not run.

## Controlled check defects

In a generated project in the Podman test image, one injected case each. No planted value was a real secret.

| Case | Exit | Counts as |
| --- | --- | --- |
| Brakeman: `eval` of a parameter | 3 | Blocked |
| RuboCop: style offenses; syntax error | 1; 1 | Blocked |
| bundler-audit: lockfile with `rack 2.0.0`; no lockfile | 1; 1 | Blocked |
| bundler-audit offline: with an existing database; `check --update`; no database | **0**; 1; 1 | First one was a false clean |
| `bin/rails test` with no test files | **0** | False clean |
| `flutter analyze`: info; warning | 1; 1 | Blocked |
| `flutter test`: no `test/`; empty `test/` | 1; 1 | Blocked |
| `flutter pub get --enforce-lockfile` without a lockfile | 1 | Blocked |
| gitleaks: committed fake token | 1 | Blocked |
| gitleaks: uncommitted fake token | **0** | Out of scope of `gitleaks git` |
| gitleaks: repository with no commits; not a repository | **0**; **0** | False clean |

Changes: generated documentation and workflows use `bin/bundler-audit check --update`; the generated workflow requires a Rails test file; both workflows require a commit before the secret scan; the generated `docs/checks.md` states what blocks and how exceptions work. The two workflow guards were not run on GitHub. Brakeman's `--ensure-latest` failure was read in the wrapper, not exercised. Dart advisories remain uncovered.
