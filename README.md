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
2. Double-click `Firehawk-Fix.bat` in File Explorer (not inside OpenCode's terminal). It closes OpenCode while resetting, repairs broken session rows, and reopens OpenCode if it was open.
3. If it reports the same egress block, reboot your router/modem to get a new IP address, then run it again.
4. If a large chat still gets a free-limit refusal after reset, switch that chat to another model/provider or wait for the quota reset. The reset cannot create free quota.

If Node.js, OpenCode, or its database is missing, the tool prints the official download link and stops without changing anything.
