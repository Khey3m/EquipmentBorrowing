param(
    [string]$PostgresBin = 'C:\Program Files\PostgreSQL\18\bin',
    [switch]$NoDesktop,
    [switch]$PrepareOnly
)
$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$demo = Join-Path $repo '.portfolio-demo'
$cluster = Join-Path $demo 'postgres'
$pgctl = Join-Path $PostgresBin 'pg_ctl.exe'
if (!(Test-Path -LiteralPath $pgctl)) { throw 'PostgreSQL binaries missing. Supply -PostgresBin.' }
New-Item -ItemType Directory -Force -Path $demo | Out-Null
$marker = Join-Path $demo 'owner.txt'
if (!(Test-Path -LiteralPath $marker)) {
    if (Test-Path -LiteralPath $cluster) { throw 'Unmarked cluster exists; refusing to adopt it.' }
    Set-Content -LiteralPath $marker -Value 'CampusEQ portfolio demo v1' -Encoding ascii
}
if ((Get-Content -LiteralPath $marker -Raw).Trim() -ne 'CampusEQ portfolio demo v1') { throw 'Unknown demo owner marker.' }
if (!(Test-Path -LiteralPath (Join-Path $cluster 'PG_VERSION'))) {
    & (Join-Path $PostgresBin 'initdb.exe') -D $cluster -U portfolio_demo --auth=trust --encoding=UTF8 --locale=C > (Join-Path $demo 'init.log')
    if ($LASTEXITCODE -ne 0) { throw 'Isolated PostgreSQL initialization failed.' }
}
& $pgctl -D $cluster status *> $null
if ($LASTEXITCODE -ne 0) {
    if (Get-NetTCPConnection -LocalPort 55441 -State Listen -ErrorAction SilentlyContinue) { throw 'Demo database port 55441 is occupied; no existing server will be used.' }
    & $pgctl -D $cluster -l (Join-Path $demo 'postgres.log') -o '-p 55441 -h 127.0.0.1' -w start
    if ($LASTEXITCODE -ne 0) { throw 'Isolated PostgreSQL startup failed.' }
}
$savedConnection = $env:EQUIPMENT_BORROWING_CONNECTION_STRING
$savedOrigin = $env:EQUIPMENT_BORROWING_API_BASE_URL
Push-Location $repo
try {
    $env:EQUIPMENT_BORROWING_CONNECTION_STRING = 'Host=127.0.0.1;Port=55441;Database=campuseq_portfolio_demo;Username=portfolio_demo;Include Error Detail=false'
    $packaged = Test-Path -LiteralPath (Join-Path $repo 'setup/EquipmentBorrowing.PortfolioDemo.exe')
    if ($packaged) {
        & (Join-Path $repo 'setup/EquipmentBorrowing.PortfolioDemo.exe')
    } else {
        & dotnet build EquipmentBorrowing.slnx -c Release --nologo
        if ($LASTEXITCODE -ne 0) { throw 'Solution build failed.' }
        & dotnet run --project tools/EquipmentBorrowing.PortfolioDemo -c Release
    }
    if ($LASTEXITCODE -ne 0) { throw 'Portfolio dataset initialization failed.' }
    if ($PrepareOnly) { Write-Output 'Portfolio database prepared. Existing records are preserved.'; return }
    $apiExe = if ($packaged) { Join-Path $repo 'api/EquipmentBorrowing.Api.exe' } else { Join-Path $repo 'src/EquipmentBorrowing.Api/bin/Release/net10.0/EquipmentBorrowing.Api.exe' }
    $api = $null
    if (Get-NetTCPConnection -LocalPort 5187 -State Listen -ErrorAction SilentlyContinue) { throw 'Demo API port 5187 is occupied; stop the previous demo before restarting.' }
    $api = Start-Process -FilePath $apiExe -ArgumentList '--urls','http://127.0.0.1:5187' -WorkingDirectory $repo -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $demo 'api.log') -RedirectStandardError (Join-Path $demo 'api-error.log')
    Set-Content -LiteralPath (Join-Path $demo 'api.pid') -Value $api.Id
    $ready = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        if ($api.HasExited) { throw 'Demo API exited before readiness.' }
        try { $null = Invoke-RestMethod 'http://127.0.0.1:5187/api/v1/equipment'; $ready = $true; break } catch { Start-Sleep -Milliseconds 300 }
    }
    if (!$ready) { throw 'Demo API did not become ready. See .portfolio-demo logs.' }
    if (!$NoDesktop) {
        $env:EQUIPMENT_BORROWING_API_BASE_URL = 'http://127.0.0.1:5187/'
        $desktopExe = if ($packaged) { Join-Path $repo 'desktop/EquipmentBorrowing.Desktop.exe' } else { Join-Path $repo 'src/EquipmentBorrowing.Desktop/bin/Release/net10.0/EquipmentBorrowing.Desktop.exe' }
        $desktop = Start-Process -FilePath $desktopExe -WorkingDirectory $repo -PassThru
        Set-Content -LiteralPath (Join-Path $demo 'desktop.pid') -Value $desktop.Id
    }
    Write-Output 'CampusEQ fictional demo ready. API: http://127.0.0.1:5187'
    Write-Output 'Data persists across restarts. Stop with tools/Stop-PortfolioDemo.ps1.'
}
finally { Pop-Location; $env:EQUIPMENT_BORROWING_CONNECTION_STRING = $savedConnection; $env:EQUIPMENT_BORROWING_API_BASE_URL = $savedOrigin }
