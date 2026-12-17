$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$release = Join-Path $repo ('artifacts/portfolio/CampusEQ-win-x64-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $release | Out-Null
Push-Location $repo
try {
    foreach ($component in @(@('src/EquipmentBorrowing.Desktop','desktop'), @('src/EquipmentBorrowing.Api','api'), @('tools/EquipmentBorrowing.PortfolioDemo','setup'))) {
        & dotnet publish $component[0] -c Release -r win-x64 --self-contained true -o (Join-Path $release $component[1])
        if ($LASTEXITCODE -ne 0) { throw ('Publish failed: ' + $component[0]) }
    }
    New-Item -ItemType Directory -Path (Join-Path $release 'tools') | Out-Null
    Copy-Item -LiteralPath (Join-Path $repo 'tools/Start-PortfolioDemo.ps1'),(Join-Path $repo 'tools/Stop-PortfolioDemo.ps1') -Destination (Join-Path $release 'tools')
    Copy-Item -LiteralPath (Join-Path $repo 'docs/PORTFOLIO_DEMO.md') -Destination (Join-Path $release 'README.md')
    $archive = $release + '.zip'
    Compress-Archive -LiteralPath $release -DestinationPath $archive
    Get-FileHash -LiteralPath $archive -Algorithm SHA256 | Select-Object Path,Hash
}
finally { Pop-Location }
