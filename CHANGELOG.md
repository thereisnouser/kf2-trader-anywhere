# Changelog

## 0.1.1

### Fixed
- Recover lost personal trader trigger contacts during the trader phase on the server and client.
- Restore the native interaction prompt after recovering contact and limit unsuccessful repair attempts to once per second.

### Changed
- Add diagnostic logging for contact loss, recovery, and trader phase transitions.
- Prepare an explicit-ID SteamCMD update manifest for the existing Workshop item; first publication remains disabled.

## 0.1.0

### Added
- Initial public source version of Trader Anywhere.
- Open all enabled trader pods during the trader phase.
- Access the standard trader menu from anywhere with the normal interaction key.
- Preserve native interaction prompts, hold-to-auto-buy, and nearby usable objects.
- Disable remote trader access during combat.
- Include a PowerShell script for compiling and brewing the UnrealScript package.
- Add a double-click Windows installer with server-directory validation, backups and file verification.
- Add a release ZIP packager and simplify installation instructions.
- Generate a ready-to-use basic server launcher without overwriting existing launch scripts.

### Notes
- The mod is not officially whitelisted by Tripwire.
