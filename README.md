# Antivirus Essential definition update fix for Synology DS1515+

An independent workaround for failed virus definition updates and expired signatures in Antivirus Essential. The original cause of the update failure has not been established.

The script uses Cisco Talos CVD-Update to retrieve databases, checks them with the installed ClamAV tools, and invokes the existing package's local update command. It does not replace or patch the antivirus engine.

## Tested environment

| Component | Version |
| --- | --- |
| NAS | DS1515+ (x86_64) |
| DSM | 7.1.1-42962 Update 10 |
| Antivirus Essential | 1.5.4-3099 |
| ClamAV | 0.103.8 |
| Python | 3.8.12 |
| CVD-Update | 1.2.0 |

One NAS was observed from December 3 to 19, 2026: 17 morning downloader checks, 16 afternoon downloads and 16 successful package updates. Other models, including DS1517+, have not been tested. See [validation](VALIDATION.md).

## Before installation

This is a root-level workaround for an existing installation with intact, verifiable signature databases. It uses an internal package interface whose stability is not guaranteed. Back up the NAS and review [security and limitations](SECURITY.md). A fresh installation using these instructions has not been independently tested. Do not use this as a recovery tool for missing or corrupt databases.

## Installation

The tested script uses the fixed path `/volume1/Automation/ClamAV`. Do not use a shared directory writable by ordinary users. The entire path, including its ancestors, must be protected against unauthorized modification. DSM ACLs must also be checked; Unix mode bits alone are insufficient.

On the NAS, after reviewing the repository and dependency provenance, an administrator can prepare the dedicated directory and Python environment. Run the following as an administrator with sudo; do not overwrite an existing installation.

```sh
sudo mkdir -p /volume1/Automation/ClamAV
sudo chmod 700 /volume1/Automation/ClamAV
sudo mkdir -p /volume1/Automation/ClamAV/scripts /volume1/Automation/ClamAV/config /volume1/Automation/ClamAV/database /volume1/Automation/ClamAV/backup /volume1/Automation/ClamAV/logs/scripts
sudo python3 -m venv /volume1/Automation/ClamAV/venv
```

Review the dependency and its transitive dependencies before installing into the protected virtual environment. The tested dependency versions are recorded in VALIDATION.md; requirements.txt pins only the direct dependency. Install CVD-Update 1.2.0 using the virtual environment's pip. Follow the upstream [CVD-Update documentation](https://github.com/Cisco-Talos/cvdupdate) for initialization. Copy the supplied configuration example to `config/config.json` and the script to `scripts/update-definitions.sh` under the dedicated directory. Do not copy state from another installation. Confirm that all files are root-controlled and that the package paths used by the script exist.

Before scheduling, review the script and run it manually only while Antivirus Essential is idle. This is a live update, not a dry run. Inspect the final deployment status in the script log and the package UI; an early download success message does not establish successful deployment.

In DSM Task Scheduler, create a root user-defined task with this command:

```sh
/bin/sh /volume1/Automation/ClamAV/scripts/update-definitions.sh
```

The tested schedule is 04:00 and 16:00 daily. DSM abnormal termination email can be enabled if mail is configured; delivery and recovery alerts have not been validated. Do not disable existing package protections.

## Removal and recovery

Disable the scheduled task first and ensure no update is running. Preserve logs and backups. Archive the dedicated workaround directory if no longer needed. Do not delete or manually overwrite package databases. If import fails, inspect the package status and seek a verified recovery procedure; automatic rollback is not provided. Removing the workaround does not revert installed definitions.

## License and independence

[MIT](LICENSE). External dependencies retain their own licenses. No vendor binaries or signature databases are included. Product names identify compatibility only; this project is not affiliated with or endorsed by Synology or the ClamAV project.
