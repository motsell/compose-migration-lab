# Same file, different volume

Imagine the second directory is your destination server. Before you start it, predict the result: will an identical YAML file mount the original database or a new physical volume? There is no backup restoration yet.

`bash /tmp/motsell-compose-migration-assets/lab.sh target`{{exec}}

The script prints the actual physical volume names from `docker compose config --format json` and compares them with the running containers' mounts. The logical volume key in both files is `pgdata`, but the physical names differ. PostgreSQL initialized a new empty database; the table is still present in the original database.

The command also runs `docker compose -p <source-project> config --format json`{{}} against the destination YAML. Notice how matching project names yield the same physical volume name.

That last command is **configuration only**: do not run `up` with that project name. Running two databases against the same data directory can corrupt data. On another host, using the same volume name does not transfer any bytes.

Click CHECK before moving on. It requires the source data to remain intact, two distinct mounted database volumes, and no `migration_probe` table on the target.
