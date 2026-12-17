# CampusEQ

A campus equipment borrowing system by Kheirt Michael Sumael. A native Avalonia workspace uses an ASP.NET Core API to manage student eligibility, equipment, checkout, returns, and history in PostgreSQL.

![CampusEQ equipment catalog](docs/lab5/session8-client-evidence.png)

## Try the fictional demo

Windows prerequisites: .NET 10 SDK and PostgreSQL 18 binaries.

```powershell
powershell -NoProfile -File tools/Start-PortfolioDemo.ps1
```

The launcher creates its own local PostgreSQL cluster, fictional dataset, and API. Existing database services and saved credentials are not used. Changes persist across restarts.

See the [demo and package guide](docs/PORTFOLIO_DEMO.md) for the walkthrough, stop command, prerequisites, and local Windows package creation.

## Architecture

`Avalonia → HTTP contracts → ASP.NET Core → Application services → EF Core / Npgsql → PostgreSQL`

The desktop receives an API origin rather than database credentials. The server owns validation and transactions. Portfolio setup is a separate guarded executable; normal application startup does not reset the database.

## Verification

The refinement run passed **76 backend, 23 UI/client, and 29 API tests**, with zero skips. The Release solution build had zero warnings/errors.

A self-contained Windows package was produced locally. Its API/database startup, checkout, complete process restart, persisted read-back, and return passed on the developer PC. Native interactive walkthrough and another-machine acceptance remain separate checks.

See [review evidence](docs/PORTFOLIO_REVIEW.md). Existing lab setup and historical records are preserved in [README_HISTORY.md](README_HISTORY.md).

## Package

```powershell
powershell -NoProfile -File tools/Publish-PortfolioDemo.ps1
```

Creates a local ZIP containing desktop, API, setup tool, .NET runtime, and launch/stop scripts. PostgreSQL binaries remain a separate prerequisite. This does not upload a GitHub release.

Academic software with fictional demo data. This revision offers a local demo; internet-facing API access requires a separate hosting and authorization design.
