# Create something you can verify

First, prepare a private lab directory. The same Compose file is copied into two differently named subdirectories. Compose derives a default project name from each directory. The script refuses non-local Docker contexts or existing lab state.

`bash /tmp/motsell-compose-migration-assets/lab.sh prepare`{{exec}}

Read the two file templates before starting the source:

`sed -n '1,120p' /tmp/motsell-compose-migration-assets/compose.yaml /tmp/motsell-compose-migration-assets/seed.sql`{{exec}}

The source command runs `docker compose up -d --wait` against the first directory. It then uses `psql` to create a table and insert three synthetic rows. The container pull is the only required network download; the database itself is isolated.

`bash /tmp/motsell-compose-migration-assets/lab.sh source`{{exec}}

The result includes a row count and SHA-256 of the ordered values. The digest covers all three columns, not just the number of rows. It should begin with `3:8e5b439e`{{}}.

Click CHECK. It verifies the real source table, all three rows, the expected digest and the physical volume currently mounted by PostgreSQL.
