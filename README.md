# Firehawk Panels - OpenCode Fix

Portable Windows toolkit that resets OpenCode's free-limit lockout locally, with a mandatory signed GitHub updater.

## Requirements

- Windows 10/11 with PowerShell 5.1 or newer
- Node.js 22.5+ (LTS): https://nodejs.org/en/download
- OpenCode installed and opened once: https://opencode.ai/download
- `curl.exe` from Windows (System32): https://curl.se/windows/

## Use

Keep `Firehawk-Fix.bat` beside the `Firehawk-OpenCode-Fix` folder.

1. Download or clone this repository.
2. Run `Firehawk-Fix.bat`.
3. If it reports the same egress block, reboot your router/modem to get a new IP address, then run it again.
4. Reopen OpenCode after it finishes.

If Node.js, OpenCode, or its database is missing, the tool prints the official download link and stops without changing anything.

## Update

Updates are mandatory and come only from this repository (`PC-Softwares-Hub/OpenCode`, branch `main`). Every command first downloads `firehawk.sha256` and its RSA-4096 signature. If a newer signed version exists, it is downloaded, hash-checked, installed with backup/rollback, and re-verified.

```bat
Firehawk-OpenCode-Fix\bin\firehawk.cmd update
```

There are no override flags or environment variables. Update downloads ignore proxies, refuse redirects, require HTTPS to `raw.githubusercontent.com`, pin the connection to a validated public IPv4 address, and use System32 `curl.exe`. A bad signature, wrong key, downgrade/replay, failed install, or unreachable GitHub is refused and nothing is changed. The tool fails closed: it will not run until the signed update check succeeds.

The launcher is regenerated locally from a trusted template; executable batch logic is never downloaded from GitHub.

## Integrity

- `firehawk.cmd` verifies the manifest hash and signature before running.
- The loader verifies the pinned RSA public-key fingerprint, manifest signature, required files, all file hashes, and the exact launcher.
- The runtime re-verifies everything at startup and checks helper hashes before use.
- Manifest files allow only the expected relative paths; the launcher, manifest, and signature are reserved and cannot be listed.
- Any edit to the launcher, loader, core, helpers, wrapper, manifest, or signature breaks the toolkit with exit code 1.

The private signing key is not in this repository. Only the public key and its fingerprint are shipped.

No local check can stop a Windows administrator or the machine owner: someone who controls the PC can always bypass or replace local files. This protects against casual editing, rehashing, and unsigned patch attempts.

## Other commands

```bat
Firehawk-OpenCode-Fix\bin\firehawk.cmd doctor
Firehawk-OpenCode-Fix\bin\firehawk.cmd verify
Firehawk-OpenCode-Fix\bin\firehawk.cmd reset -Dry -NoRoute
Firehawk-OpenCode-Fix\bin\firehawk.cmd help
```
