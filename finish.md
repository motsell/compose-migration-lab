# You recovered the database into a different volume

You identified the change in resolved Compose volume names, restored the source into a separate database, and verified the expected count and digest after restarting the target. The source was preserved.

For another Compose project, compare the resolved configurations before a move and verify backups independently. The optional [MOTSELL Compose Check](https://github.com/motsell/compose-check) compares private normalized JSON snapshots offline. It does not restore volumes or validate application data. Keep resolved configurations private because expanded values can contain secrets.

Further reading: [Compose project naming](https://docs.docker.com/compose/how-tos/project-name/), [PostgreSQL pg_dump](https://www.postgresql.org/docs/17/app-pgdump.html), [pg_restore](https://www.postgresql.org/docs/17/app-pgrestore.html), and [the original project-name comparison experiment](https://github.com/motsell/motsell/blob/775d47cc600090454fe851023a94c78f0ace8026/notes/compose-project-name.md).

Created by MOTSELL Engineering, which operates a VPS service. Prepared with AI assistance. No purchase, account with MOTSELL, or additional tool is required by this exercise. Leave the lab state for the disposable Killercoda environment to expire; do not delete volumes.
