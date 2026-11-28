# Restore the data, not just the configuration

Create a custom-format PostgreSQL archive from the still-running source. The helper runs `pg_dump --format=custom`, writes a new file with private permissions, records its SHA-256, and uses `pg_restore --list` to check that the result is a readable archive. It refuses to overwrite an existing dump.

`bash /tmp/motsell-compose-migration-assets/lab.sh backup`{{exec}}

Now import the archive into the empty destination. The helper double-checks the source, both volume identities and the archive checksum, then uses `pg_restore --single-transaction --exit-on-error --no-owner --no-privileges`. No `--clean` or table deletion is used. The transaction either restores the archive or fails. Restore only this lab's own archive: an untrusted dump can execute SQL chosen by its creator.

`bash /tmp/motsell-compose-migration-assets/lab.sh restore`{{exec}}

Both databases should now report the same row count and SHA-256. That gives stronger evidence than a healthy container, matching volume names or a dump file that merely exists.

Click CHECK. It queries both databases again and checks the archive and their independent physical volumes.
