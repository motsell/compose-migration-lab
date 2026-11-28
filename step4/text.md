# Restart, then read the data again

A successful query immediately after restore is not the end of the drill. Restart only the destination container, leaving its named volume mounted and the source running.

`bash /tmp/motsell-compose-migration-assets/lab.sh restart`{{exec}}

The helper records the target container ID, start timestamp and physical volume before restarting it with `docker compose restart db`. It waits until PostgreSQL is ready again and repeats the row count and digest checks.

Click CHECK. It verifies the actual changed start timestamp on the same target container, the same mounted target volume, the still-unchanged source container and data, and the complete restored target data.

This is a tested migration technique for a small isolated database, not a production disaster-recovery certification. Real migrations also need version/extension compatibility, backups of application files, a controlled write freeze or replication cutover, and application-level checks. Keep original data and verified independent backups until the new service has passed those checks.
