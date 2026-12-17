# CampusEQ portfolio demo

A real Avalonia desktop client, ASP.NET Core API, and PostgreSQL database, with a separate fictional dataset. This is a local academic demo; no internet-facing API is configured.

## Start

On Windows x64, install PostgreSQL 18 binaries first. The launcher creates its own cluster under `.portfolio-demo/postgres`, listening only on 127.0.0.1:55441. It does not use a saved connection string or an existing PostgreSQL service.

From the source checkout:

```powershell
powershell -NoProfile -File tools/Start-PortfolioDemo.ps1
```

The source launcher also needs .NET 10 SDK. The packaged Windows release includes the .NET runtime, so it needs PostgreSQL binaries but no SDK. Pass `-PostgresBin <directory>` if PostgreSQL is installed elsewhere. Use a writable folder after extracting the entire ZIP.

The launcher starts the API at http://127.0.0.1:5187 and opens the desktop client. `-NoDesktop` starts only the API/database. `-PrepareOnly` initializes data without starting the API/client.

The dedicated local cluster uses trust authentication for its fictional demo data. It is not a production database or a public service. The fixed demo ports must be free; the launcher refuses to attach to another server on an occupied port.

## Walkthrough

1. Open Equipment catalog. DSLR Camera, Portable Projector, and USB Microphone begin available. Development Laptop begins on loan.
2. Select Ana Rivera (fictional), select an available item, and choose a future return date. Confirm the borrowing through the application.
3. Open active borrowings and return the new loan. Check that the item becomes available again.
4. Look up Ana's borrowing history. An older returned loan is included to make history visible from the first launch.
5. Try restricted student Cam Reyes (fictional) to see the eligibility rule.
6. Explore multi-item checkout, student/equipment management, and search.
7. Close and restart. Saved loans and edits are retained; the launcher never resets an existing dataset.

Stop the owned processes with:

```powershell
powershell -NoProfile -File tools/Stop-PortfolioDemo.ps1
```

No deletion/reset command is provided. To start a fresh independent demo, extract a separate copy into a new folder after stopping the old copy. Only one copy may use the fixed ports at a time.

## Build a Windows package

From source with .NET 10 SDK:

```powershell
powershell -NoProfile -File tools/Publish-PortfolioDemo.ps1
```

This creates a timestamped ZIP under `artifacts/portfolio/`, containing the desktop, API, setup initializer, launch/stop scripts, and this guide. It excludes databases, session data, and private configuration. Publishing here means producing a local package; it does not upload it or create a GitHub release.

## Architecture

`Avalonia → HTTP contracts → ASP.NET Core → Application services → EF Core → PostgreSQL`

The desktop only receives the API origin. Database settings remain in the API process. The demo initializer is a separate executable with strict connection guards. It migrates and seeds only the dedicated demo database and preserves existing rows.

See the repository verification record for current build/test evidence. Native interactive walkthrough and another-machine acceptance should be recorded separately from headless/UI and API tests.
