param([string]$PostgresBin = 'C:\Program Files\PostgreSQL\18\bin')
$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$demo = Join-Path $repo '.portfolio-demo'
if (!(Test-Path -LiteralPath (Join-Path $demo 'owner.txt')) -or (Get-Content -LiteralPath (Join-Path $demo 'owner.txt') -Raw).Trim() -ne 'CampusEQ portfolio demo v1') { throw 'No owned portfolio demo found.' }
foreach ($component in @('desktop','api')) {
    $pidPath = Join-Path $demo ($component + '.pid')
    if (Test-Path -LiteralPath $pidPath) {
        $demoProcessId = [int](Get-Content -LiteralPath $pidPath)
        $demoProcess = Get-Process -Id $demoProcessId -ErrorAction SilentlyContinue
        $expected = if ($component -eq 'api') { Join-Path $repo 'src/EquipmentBorrowing.Api/bin/Release/net10.0/EquipmentBorrowing.Api.exe' } else { Join-Path $repo 'src/EquipmentBorrowing.Desktop/bin/Release/net10.0/EquipmentBorrowing.Desktop.exe' }
        if (Test-Path -LiteralPath (Join-Path $repo 'setup/EquipmentBorrowing.PortfolioDemo.exe')) {
            $expected = if ($component -eq 'api') { Join-Path $repo 'api/EquipmentBorrowing.Api.exe' } else { Join-Path $repo 'desktop/EquipmentBorrowing.Desktop.exe' }
        }
        if ($demoProcess -and $demoProcess.Path -eq $expected) { Stop-Process -Id $demoProcessId }
    }
}
& (Join-Path $PostgresBin 'pg_ctl.exe') -D (Join-Path $demo 'postgres') -m fast -w stop
if ($LASTEXITCODE -ne 0) { throw 'Demo PostgreSQL did not stop cleanly.' }
Write-Output 'Demo processes stopped; persistent data retained.'
