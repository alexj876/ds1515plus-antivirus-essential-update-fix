# Security and limitations

- Runs as root; protect the base path, ancestors, configuration, virtual environment and script from unauthorized writes, including DSM ACLs.
- The original script checks database versions and verification output, rejects downgrades and same-version content changes, tests engine compatibility, backs up existing files and compares installed files after import.
- The initial download success message precedes deployment. Check the final deployment message and package status.
- Busy checks are not atomic. An import failure may leave partial package state or staging files. Automatic rollback is not implemented.
- Downloader log and cdiff rotation are configured for 30 entries. Script logs and deployment backups have no automatic retention; monitor disk usage and review them manually.
- The legacy engine remains unpatched by this workaround. Current signatures do not eliminate engine vulnerabilities.
- The internal package API may change. Do not assume compatibility with other models or versions.
- The dependency pin is not a full reproducible lock or a vulnerability audit. Review upstream dependencies before installation.
- Do not publish raw logs, state files or credentials when reporting problems.
