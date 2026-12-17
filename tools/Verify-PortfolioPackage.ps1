param([Parameter(Mandatory=$true)][string]$PackageDirectory)
$ErrorActionPreference = 'Stop'
$package = [IO.Path]::GetFullPath($PackageDirectory)
if (!(Test-Path -LiteralPath (Join-Path $package 'setup/EquipmentBorrowing.PortfolioDemo.exe'))) { throw 'Expected packaged demo initializer.' }
$launcher = Join-Path $package 'tools/Start-PortfolioDemo.ps1'
$stopper = Join-Path $package 'tools/Stop-PortfolioDemo.ps1'
& $launcher -NoDesktop
try {
    $origin='http://127.0.0.1:5187/api/v1'
    $students=Invoke-RestMethod ($origin+'/students')
    $equipment=Invoke-RestMethod ($origin+'/equipment?available=true')
    $student=@($students | Where-Object studentNumber -eq 'DEMO-001')[0]
    $item=@($equipment)[0]
    if (!$student -or !$item) { throw 'The package requires a fresh fictional dataset for this check.' }
    $due = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTime]::UtcNow,'Singapore Standard Time').Date.AddDays(2).ToString('yyyy-MM-dd')
    $body = @{studentId=$student.id;equipmentId=$item.id;expectedReturnDate=$due}|ConvertTo-Json
    $loan=Invoke-RestMethod -Method Post -Uri ($origin+'/borrowings') -ContentType application/json -Body $body
    & $stopper
    & $launcher -NoDesktop
    $saved=Invoke-RestMethod ($origin+'/borrowings/'+$loan.id)
    if ($saved.id -ne $loan.id -or $saved.status -ne 'Active') { throw 'Loan did not persist across a package process restart.' }
    $returned=Invoke-RestMethod -Method Post -Uri ($origin+'/borrowings/'+$loan.id+'/return') -ContentType application/json -Body '{}'
    if ($returned.status -ne 'Returned') { throw 'Return was not persisted.' }
    Write-Output 'PASS: packaged API and real PostgreSQL checkout, full process restart, read-back, and return.'
}
finally { & $stopper }
