#!/usr/bin/env bash
set -euo pipefail
umask 077

# These fixed paths are inside the disposable scenario VM. No cleanup commands.
ROOT=/tmp/motsell-compose-migration-lab
ASSETS=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
EXPECTED='3:8e5b439eeebb81259daad0d0c1f73860f9ca2591d87704b3e6c6c3e046d8b2a9'
DIGEST_SQL="SELECT count(*)::text || ':' || encode(sha256(convert_to(string_agg(id::text || '|' || note || '|' || amount_cents::text, chr(10) ORDER BY id), 'UTF8')), 'hex') FROM public.migration_probe;"

fail() { printf 'STOP: %s\n' "$*" >&2; exit 1; }

guard_vm() {
    [[ $(uname -s) == Linux ]] || fail 'Use a disposable Linux VM, not a host computer.'
    [[ -f /etc/killercoda/host || ${MOTSELL_LAB_ISOLATED_VM:-} == 1 ]] ||
        fail 'Open this exercise in Killercoda. Local reproduction requires an explicitly acknowledged disposable Linux VM.'
    [[ -z ${DOCKER_HOST:-} && -z ${DOCKER_CONTEXT:-} ]] || fail 'Unset remote Docker context/host overrides in the disposable VM.'
    [[ $(docker context show) == default ]] || fail 'The exercise requires the local default Docker context.'
    [[ $(docker context inspect default --format '{{.Endpoints.docker.Host}}') == unix:///var/run/docker.sock ]] ||
        fail 'The default context is not the local system Docker socket.'
    docker --context default compose version >/dev/null
    # Explicit file, project directory and env file; no inherited Compose project settings.
    unset COMPOSE_PROJECT_NAME COMPOSE_FILE COMPOSE_PROFILES COMPOSE_ENV_FILES COMPOSE_REMOVE_ORPHANS
}

load_layout() {
    [[ -d $ROOT && ! -L $ROOT && -O $ROOT && -f $ROOT/run-id && ! -L $ROOT/run-id ]] || fail 'Run prepare first.'
    [[ -f $ROOT/empty.env && ! -L $ROOT/empty.env && ! -s $ROOT/empty.env ]] || fail 'Unexpected environment file.'
    IFS= read -r RUN_ID < "$ROOT/run-id"
    [[ $RUN_ID =~ ^[a-f0-9]{12}$ ]] || fail 'Unexpected lab ID.'
    SOURCE_PROJECT="motsell-kc-source-$RUN_ID"
    TARGET_PROJECT="motsell-kc-target-$RUN_ID"
    SOURCE_DIR="$ROOT/$SOURCE_PROJECT"
    TARGET_DIR="$ROOT/$TARGET_PROJECT"
    DUMP="$ROOT/source.dump"
    for dir in "$SOURCE_DIR" "$TARGET_DIR"; do
        [[ -d $dir && ! -L $dir && -O $dir && -f $dir/compose.yaml && ! -L $dir/compose.yaml ]] || fail 'Unexpected lab directory or file.'
        cmp -s "$ASSETS/compose.yaml" "$dir/compose.yaml" || fail 'The lab Compose file changed. Start a fresh scenario instead of reusing it.'
    done
}

dc() {
    local side=$1 dir
    shift
    case $side in
        source) dir=$SOURCE_DIR ;;
        target) dir=$TARGET_DIR ;;
        *) fail 'Unknown lab project' ;;
    esac
    docker --context default compose --project-directory "$dir" --env-file "$ROOT/empty.env" -f "$dir/compose.yaml" "$@"
}

config_volume() {
    local side=$1
    shift
    dc "$side" "$@" config --format json | python3 -c 'import json, sys; print(json.load(sys.stdin)["volumes"]["pgdata"]["name"])'
}

container_id() {
    local id
    id=$(dc "$1" ps -q db)
    [[ $id =~ ^[0-9a-f]{12,64}$ ]] || fail "No single running database in $1 project."
    printf '%s\n' "$id"
}

mounted_volume() {
    local id
    id=$(container_id "$1") || return 1
    docker --context default container inspect --format '{{range .Mounts}}{{if and (eq .Type "volume") (eq .Destination "/var/lib/postgresql/data")}}{{.Name}}{{end}}{{end}}' "$id"
}

identity() {
    local side=$1 id
    id=$(container_id "$side")
    docker --context default container inspect --format '{{.Id}}|{{.State.StartedAt}}' "$id" | tr -d '\n'
    printf '|%s\n' "$(mounted_volume "$side")"
}

sql() {
    local side=$1
    shift
    dc "$side" exec -T db psql -X -w -qAt -v ON_ERROR_STOP=1 -U migration_lab -d migration_lab "$@"
}

has_no_table() {
    [[ $(sql "$1" -c "SELECT to_regclass('public.migration_probe') IS NULL;") == t ]]
}

assert_data() {
    local side=$1 actual
    actual=$(sql "$side" -c "$DIGEST_SQL")
    [[ $actual == "$EXPECTED" ]] || fail "$side row count or digest differs from the fixture."
    printf '%s COUNT:SHA256 %s\n' "$side" "$actual"
}

assert_source() {
    [[ -f $ROOT/source.identity && ! -L $ROOT/source.identity ]] || fail 'Complete the source step first.'
    [[ $(identity source) == "$(<"$ROOT/source.identity")" ]] || fail 'The source container, start time or data volume changed.'
    [[ $(config_volume source) == "${SOURCE_PROJECT}_pgdata" && $(mounted_volume source) == "${SOURCE_PROJECT}_pgdata" ]] ||
        fail 'The source volume is not the expected named lab volume.'
    assert_data source
}

assert_pair() {
    assert_source
    local target_volume
    target_volume=$(config_volume target)
    [[ $target_volume == "${TARGET_PROJECT}_pgdata" && $(mounted_volume target) == "$target_volume" ]] || fail 'Wrong target volume.'
    [[ $(mounted_volume source) != "$target_volume" && $(container_id source) != "$(container_id target)" ]] || fail 'Source and target must be separate.'
    # Only evaluate config with -p. Never start the target under the source project name.
    [[ $(config_volume target -p "$SOURCE_PROJECT") == "$(config_volume source)" ]] || fail 'Explicit project-name comparison failed.'
}

assert_backup() {
    [[ -f $DUMP && ! -L $DUMP && -s $DUMP ]] || fail 'Custom dump missing or empty.'
    [[ -f $ROOT/source.dump.sha256 && ! -L $ROOT/source.dump.sha256 ]] || fail 'Dump checksum missing.'
    [[ $(sha256sum < "$DUMP") == "$(<"$ROOT/source.dump.sha256")" ]] || fail 'Dump bytes have changed.'
    dc target exec -T db pg_restore --list < "$DUMP" >/dev/null
}

assert_restored() {
    assert_pair
    assert_backup
    assert_data target
}

assert_unused_project() {
    local project=$1 containers volumes
    containers=$(docker --context default ps -aq --filter "label=com.docker.compose.project=$project")
    volumes=$(docker --context default volume ls --filter "name=${project}_pgdata" --format '{{.Name}}')
    [[ -z $containers && -z $volumes ]] || fail 'A matching lab project or named volume already exists. Open a fresh environment; do not delete it.'
}

case ${1:-} in
    prepare)
        guard_vm
        [[ ! -e $ROOT && ! -L $ROOT ]] || fail 'Lab workspace already exists. Use the current lab or restart the disposable VM.'
        mkdir -m 700 -- "$ROOT"
        run_id=$(od -An -N6 -tx1 /dev/urandom | tr -d ' \n')
        [[ $run_id =~ ^[a-f0-9]{12}$ ]] || fail 'Could not create an isolated lab ID.'
        printf '%s\n' "$run_id" > "$ROOT/run-id"
        : > "$ROOT/empty.env"
        for project in "motsell-kc-source-$run_id" "motsell-kc-target-$run_id"; do
            mkdir -m 700 -- "$ROOT/$project"
            cp -- "$ASSETS/compose.yaml" "$ROOT/$project/compose.yaml"
            assert_unused_project "$project"
        done
        load_layout
        printf 'Source: %s\nTarget: %s\n' "$SOURCE_DIR" "$TARGET_DIR"
        printf 'Identical Compose files. No containers or volumes started yet.\n'
        ;;
    source)
        guard_vm; load_layout
        assert_unused_project "$SOURCE_PROJECT"
        dc source up -d --wait --wait-timeout 90 db
        has_no_table source || fail 'Source is not a fresh database.'
        sql source < "$ASSETS/seed.sql"
        assert_data source
        identity source > "$ROOT/source.identity"
        assert_source
        ;;
    target)
        guard_vm; load_layout; assert_source
        assert_unused_project "$TARGET_PROJECT"
        dc target up -d --wait --wait-timeout 90 db
        assert_pair
        has_no_table target || fail 'Destination is not empty.'
        printf 'Source physical volume: %s\n' "$(config_volume source)"
        printf 'Target physical volume: %s\n' "$(config_volume target)"
        printf 'Target config with -p source (config only): %s\n' "$(config_volume target -p "$SOURCE_PROJECT")"
        printf 'Target migration_probe table does not exist. The source is intact.\n'
        ;;
    backup)
        guard_vm; load_layout; assert_pair
        has_no_table target || fail 'Destination is not empty.'
        [[ ! -e $DUMP && ! -L $DUMP ]] || fail 'Dump already exists; do not overwrite it.'
        [[ ! -e $ROOT/source.dump.sha256 && ! -L $ROOT/source.dump.sha256 ]] || fail 'Dump checksum already exists.'
        ( set -C; dc source exec -T db pg_dump -U migration_lab -d migration_lab --format=custom > "$DUMP" )
        ( set -C; sha256sum < "$DUMP" > "$ROOT/source.dump.sha256" )
        assert_backup
        printf 'Custom archive: %s (%s bytes)\n' "$DUMP" "$(wc -c < "$DUMP")"
        ;;
    restore)
        guard_vm; load_layout; assert_pair; assert_backup
        has_no_table target || fail 'Destination is not empty; no overwrite or clean restore allowed.'
        dc target exec -T db pg_restore --exit-on-error --single-transaction --no-owner --no-privileges -U migration_lab -d migration_lab < "$DUMP"
        assert_restored
        ;;
    restart)
        guard_vm; load_layout; assert_restored
        [[ ! -e $ROOT/target-before-restart && ! -L $ROOT/target-before-restart ]] || fail 'Restart baseline already recorded; run the final CHECK.'
        identity target > "$ROOT/target-before-restart"
        dc target restart --timeout 20 db
        ready=false
        for ((attempt=0; attempt<45; attempt++)); do
            if dc target exec -T db pg_isready -h 127.0.0.1 -U migration_lab -d migration_lab >/dev/null 2>&1; then
                ready=true; break
            fi
            sleep 2
        done
        [[ $ready == true ]] || fail 'Destination did not become ready within 90 seconds.'
        assert_restored
        ;;
    check-source)
        guard_vm; load_layout; assert_source
        ;;
    check-empty-target)
        guard_vm; load_layout; assert_pair
        has_no_table target || fail 'Destination must still be empty; check before restoring.'
        printf 'Both projects have distinct mounted volumes. Source table exists; target table does not.\n'
        ;;
    check-restored)
        guard_vm; load_layout; assert_restored
        ;;
    check-restarted)
        guard_vm; load_layout; assert_restored
        [[ -f $ROOT/target-before-restart && ! -L $ROOT/target-before-restart ]] || fail 'Run the restart step first.'
        IFS='|' read -r before_id before_start before_volume < "$ROOT/target-before-restart"
        IFS='|' read -r after_id after_start after_volume <<< "$(identity target)"
        [[ -n $before_start && -n $after_start && $after_id == "$before_id" && $after_volume == "$before_volume" && $after_start != "$before_start" ]] ||
            fail 'The same target container and volume were not observed with a changed start time.'
        printf 'The destination restarted on the same volume; all three rows and SHA-256 agree with the unchanged source.\n'
        ;;
    *)
        printf 'Usage: %s {prepare|source|target|backup|restore|restart|check-source|check-empty-target|check-restored|check-restarted}\n' "$0" >&2
        exit 2
        ;;
esac
