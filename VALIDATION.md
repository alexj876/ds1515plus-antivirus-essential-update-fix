# Validation

Observed on one DS1515+, December 3–19, 2026: 17 morning downloader checks, 16 afternoon database downloads, and 16 successful Antivirus Essential update events (December 3–18). These are observational records, not a complete failure-path test. No fresh-install, recovery or notification test is claimed.

The published script is byte-for-byte identical to the tested source. SHA-256:

```
671241567ebfe85908d3813be9950934c6d39e4e180269328308d9c8f9917f97
```

The archive script hash matches the hash reported by the NAS. Shell syntax checked with `/bin/sh -n` both on the NAS and in the packaging environment.

## Observed Python environment

```text
certifi==2026.11.20
charset-normalizer==3.5.3
click==8.1.8
colorama==0.4.6
colorlog==6.12.0
cvdupdate==1.2.0
dnspython==2.6.1
idna==3.15
packaging==26.2
pip==21.1.1
rangehttpserver==1.4.0
requests==2.32.4
setuptools==56.0.0
urllib3==2.2.3
```

These versions are observations, not a security endorsement or a lock file.
