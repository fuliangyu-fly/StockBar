# Security Policy

## Reporting A Vulnerability

Please report security issues privately through GitHub Security Advisories if available, or by opening an issue with minimal public detail and asking for a private contact path.

Do not include private watchlists, local reports, SQLite files, credentials, or personal financial data in public issues.

## Scope

Security-sensitive areas include:

- Local data storage paths.
- Handling of user configuration and position data.
- Network requests to public data providers.
- App launch behavior and macOS permissions.

## Data Handling

StockBar is designed to keep user data local. Changes that introduce uploads, telemetry, account systems, or external persistence must be explicit, documented, and disabled by default unless there is a clear reason.
