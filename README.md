# Restore PostgreSQL into a new Docker Compose project

[Русский](README.ru.md)

Move a Compose project to another directory and PostgreSQL may start with an empty database, even though the old volume still exists. This 10–15 minute drill creates that situation, restores a PostgreSQL custom archive into a separate volume, and checks the restored data after restarting the destination. It uses three synthetic rows, not a complete live-server migration.

The scenario is in [`postgres-restore/`](postgres-restore/), using Ubuntu and the [official Killercoda asset layout](https://github.com/killercoda/scenario-examples/tree/main/upload-assets). Every lab operation begins with a visible terminal command; the launch runs no hidden foreground or background scripts. The GitHub version is ready for an isolated Linux VM. Hosted Killercoda availability has not yet been verified.

## Safety and reproduction

Run in an empty disposable Killercoda Ubuntu environment or an independently approved disposable Linux VM **only**. Do not use a laptop's shared Docker daemon or a production/remote Docker context. The helper checks the VM marker (or an explicit disposable-VM acknowledgement for isolated QA), Linux, local default Docker context and exact lab directory. It rejects existing project containers/volumes for fresh starts, uses a random suffix in both project directory names, and checks the actual container/mount identities before restore. It never deletes any volume or runs a second database under the source project name. Both containers have `network_mode: none` and no ports. The password is a public disposable fixture; never substitute a real one.

In a disposable test VM only, place the three files from [`postgres-restore/assets/`](postgres-restore/assets/) into `/tmp/motsell-compose-migration-assets/` (new directory), then set `MOTSELL_LAB_ISOLATED_VM=1` if the VM is not Killercoda. Run the following in order, checking each step *before* going to the next:

```sh
lab=/tmp/motsell-compose-migration-assets/lab.sh
bash "$lab" prepare
bash "$lab" source
bash "$lab" check-source
bash "$lab" target
bash "$lab" check-empty-target
bash "$lab" backup
bash "$lab" restore
bash "$lab" check-restored
bash "$lab" restart
bash "$lab" check-restarted
```

The verification wrappers in each `postgres-restore/step*/verify.sh` use that same asset path. A fresh test should start with an empty disposable VM. Mutating steps intentionally refuse to overwrite existing source/target or dump state. If a startup fails midway, inspect it or start a fresh disposable environment; do not use volume deletion as a retry mechanism.

The pinned official [PostgreSQL 17-alpine manifest](https://hub.docker.com/v2/repositories/library/postgres/tags/17-alpine) was observed on 28 November 2026: `sha256:f9cf3e1f0066f0eb0c48707d864f0ac5941e9ff454a072077d97a4d278d07d73`, with linux/amd64 and linux/arm64 variants. The image pin is immutable; no packages, npm dependencies, external shell scripts, API credentials or third-party services are required. Python 3 standard library reads only normalized synthetic Compose JSON. A registry mirror/pull may be required to obtain the official image.

Expected `COUNT:SHA256`: `3:8e5b439eeebb81259daad0d0c1f73860f9ca2591d87704b3e6c6c3e046d8b2a9`, computed over `1|alpha|125`, `2|bravo|800`, and `3|charlie|1500`, separated by newline bytes with no trailing newline. Verification queries PostgreSQL and checks the actual mounted names and source/destination start times. Try the checks before source start, before target start, before restore, and before restart: they must fail.

## Test results (28 November 2026)

In a disposable Ubuntu 24.04 ARM64 VM (Docker 29.1.3, Compose 2.40.3, PostgreSQL 17.12), all four verification steps and 14 negative checks passed. The source and target used distinct volumes; both returned count 3 and the same SHA-256 before and after restarting the destination. The source container's start time did not change. ShellCheck 0.9.0 reported no findings. The scenario files here are byte-identical to that tested revision; only their repository directory has moved.

## Beyond the drill

[Compose Check](https://github.com/motsell/compose-check) compares two resolved configurations before a move. Use an independent database restore check as well. For a real server, the [Docker VPS setup and migration guide](https://motsell.com/en/vps-docker?utm_source=github&utm_medium=repository&utm_campaign=compose_check_20261119&utm_content=lab_readme) covers the wider preparation and provides an optional self-managed VPS from MOTSELL in Germany or Finland. No purchase is required to use this lab.

Localized Docker and PostgreSQL migration notes: [Deutsch](https://github.com/motsell/motsell/blob/main/notes/vps-docker-n8n.de.md) · [Español](https://github.com/motsell/motsell/blob/main/notes/vps-docker-n8n.es.md) · [Français](https://github.com/motsell/motsell/blob/main/notes/migration-docker-compose-postgresql.fr.md) · [日本語](https://github.com/motsell/motsell/blob/main/notes/vps-docker-n8n.ja.md) · [Português (BR)](https://github.com/motsell/motsell/blob/main/notes/docker-compose-dev-producao-postgres.pt-br.md) · [Türkçe](https://github.com/motsell/motsell/blob/main/notes/railway-render-vps-docker-postgres.tr.md) · [中文](https://github.com/motsell/motsell/blob/main/notes/n8n-docker-migration-alipay.zh-cn.md) · [RU: VPS для Docker и PostgreSQL](https://motsell.com/ru/vps-docker?utm_source=github&utm_medium=referral&utm_campaign=i18n_wave3_20261218&utm_content=lab_readme_ru#order).

MOTSELL Engineering operates the VPS service and prepared this lab with AI assistance. The source is available under the [MIT License](LICENSE).
