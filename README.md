# PostgreSQL Compose migration drill — Killercoda candidate

An unpublished 10–15 minute scenario. Two directories share identical Compose YAML but create separate physical PostgreSQL volumes. The exercise restores a custom archive, checks an exact deterministic three-row digest and verifies persistence after a real target restart. It is a small, intentionally synthetic exercise, not a complete live-server migration.

`index.json` follows [Killercoda creator documentation](https://killercoda.com/creators) and the [official upload-assets example](https://github.com/killercoda/scenario-examples/tree/main/upload-assets): `details.intro`, `steps[].text`, `steps[].verify`, `details.finish`, `details.assets.host01`, `backend.imageid=ubuntu`. Every lab operation is initiated by a visible terminal command. No hidden foreground or background scripts run on launch.

## Safety and reproduction

Run in an empty disposable Killercoda Ubuntu environment or an independently approved disposable Linux VM **only**. Do not use a laptop's shared Docker daemon or a production/remote Docker context. The helper checks the VM marker (or an explicit disposable-VM acknowledgement for isolated QA), Linux, local default Docker context and exact lab directory. It rejects existing project containers/volumes for fresh starts, uses a random suffix in both project directory names, and checks the actual container/mount identities before restore. It never deletes any volume or runs a second database under the source project name. Both containers have `network_mode: none` and no ports. The password is a public disposable fixture; never substitute a real one.

In a disposable test VM only, place the three files from `assets/` into `/tmp/motsell-compose-migration-assets/` (new directory), then set `MOTSELL_LAB_ISOLATED_VM=1` if the VM is not Killercoda. Run the following in order, checking each step *before* going to the next:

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

The verification wrappers in each `step*/verify.sh` use that same asset path. A fresh test should start with an empty disposable VM. Mutating steps intentionally refuse to overwrite existing source/target or dump state. If a startup fails midway, inspect it or start a fresh disposable environment; do not use volume deletion as a retry mechanism.

The pinned official [PostgreSQL 17-alpine manifest](https://hub.docker.com/v2/repositories/library/postgres/tags/17-alpine) was observed on 28 November 2026: `sha256:f9cf3e1f0066f0eb0c48707d864f0ac5941e9ff454a072077d97a4d278d07d73`, with linux/amd64 and linux/arm64 variants. The image pin is immutable; no packages, npm dependencies, external shell scripts, API credentials or third-party services are required. Python 3 standard library reads only normalized synthetic Compose JSON. A registry mirror/pull may be required to obtain the official image.

Expected `COUNT:SHA256`: `3:8e5b439eeebb81259daad0d0c1f73860f9ca2591d87704b3e6c6c3e046d8b2a9`, computed over `1|alpha|125`, `2|bravo|800`, and `3|charlie|1500`, separated by newline bytes with no trailing newline. Verification uses PostgreSQL itself and the actual mounted names, source start identity, and destination start identity before/after restart; no fake completion flags. Test the false checks too: before source start, before target start, before restore, and before restart. They must not report success. No claim of a completed isolated runtime check until an actual test passes.

## Publication gate

Proposed license MIT; see `LICENSE`. This draft has not been published, registered with Killercoda or connected to a GitHub repository. Before distribution, run the exact files in an isolated VM, negative checks, static defensive AppSec review, shell/JSON checks, file allowlist and secret scan; record actual versions and results. Verify the owner approves the license and the platform's creator terms before publishing. No personal attribution, paid promotion or VPS sales CTA. The final optional links are to the existing open-source tool and methodology; they are not necessary to finish.
