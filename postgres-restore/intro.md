# Your Compose file moved. Where did the rows go?

A directory rename can change the physical volume name Docker Compose uses. The new PostgreSQL container can be healthy, while its database is empty.

In this drill you'll run the same Compose file in two directories, watch that happen, restore a logical backup into the second database, and check its contents after a real restart. Expect about 10–15 minutes, depending on the image download.

Use only this disposable Killercoda terminal. The lab uses a pinned official PostgreSQL 17 image, two isolated containers without network access or exposed ports, and three fictional rows. Never upload your own Compose configuration, dump, password or customer data. The original lab database stays running; nothing in the exercise deletes volumes.

Click START to begin. Each step has a CHECK that queries the actual Docker and PostgreSQL state.
