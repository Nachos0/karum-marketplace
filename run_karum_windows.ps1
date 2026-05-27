$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Logs = Join-Path $Root ".runlogs"
New-Item -ItemType Directory -Force -Path $Logs | Out-Null

function Start-LoggedProcess {
    param(
        [Parameter(Mandatory = $true)] [string] $FilePath,
        [Parameter(Mandatory = $true)] [string] $Arguments,
        [Parameter(Mandatory = $true)] [string] $WorkingDirectory,
        [Parameter(Mandatory = $true)] [string] $OutLog,
        [Parameter(Mandatory = $true)] [string] $ErrLog
    )

    Start-Process `
        -FilePath $FilePath `
        -ArgumentList $Arguments `
        -WorkingDirectory $WorkingDirectory `
        -RedirectStandardOutput $OutLog `
        -RedirectStandardError $ErrLog `
        -WindowStyle Hidden | Out-Null
}

Write-Host "Stopping old app processes..."
Get-Process -ErrorAction SilentlyContinue |
    Where-Object { $_.ProcessName -in @("Karum.Api","dotnet","node","flutter","dart","dartaotruntime","karum_retailer","cmd") } |
    Stop-Process -Force -ErrorAction SilentlyContinue

Start-Sleep -Seconds 2

$pgBin = "C:\Program Files\PostgreSQL\17\bin"
if (Test-Path $pgBin) {
    Write-Host "Checking PostgreSQL..."
    $env:PGPASSWORD = "postgres"
    & "$pgBin\psql.exe" -U postgres -h 127.0.0.1 -p 5432 -d postgres -c "SELECT 1;" | Out-Null
}

Write-Host "Starting backend API..."
Start-LoggedProcess `
    -FilePath "cmd.exe" `
    -Arguments '/c set ConnectionStrings__DefaultConnection=Host=127.0.0.1;Port=5432;Database=karum_db;Username=postgres;Password=postgres&& set ASPNETCORE_ENVIRONMENT=Development&& set ASPNETCORE_URLS=http://0.0.0.0:5092&& dotnet run' `
    -WorkingDirectory (Join-Path $Root "Karum.Api") `
    -OutLog (Join-Path $Logs "backend.log") `
    -ErrLog (Join-Path $Logs "backend.err.log")

Write-Host "Starting admin dashboard (5173)..."
Start-LoggedProcess `
    -FilePath "cmd.exe" `
    -Arguments '/c set PATH=C:\Program Files\nodejs;%PATH% && npm.cmd run dev -- --host 0.0.0.0 --port 5173' `
    -WorkingDirectory (Join-Path $Root "admin-panel") `
    -OutLog (Join-Path $Logs "admin.log") `
    -ErrLog (Join-Path $Logs "admin.err.log")

Write-Host "Starting merchant dashboard (5174)..."
Start-LoggedProcess `
    -FilePath "cmd.exe" `
    -Arguments '/c set PATH=C:\Program Files\nodejs;%PATH% && npm.cmd run dev -- --host 0.0.0.0 --port 5174' `
    -WorkingDirectory (Join-Path $Root "merchant-dashboard") `
    -OutLog (Join-Path $Logs "merchant.log") `
    -ErrLog (Join-Path $Logs "merchant.err.log")

Write-Host "Starting Flutter Windows app..."
Start-LoggedProcess `
    -FilePath "C:\tools\flutter\bin\flutter.bat" `
    -Arguments "run -d windows" `
    -WorkingDirectory (Join-Path $Root "karum_retailer") `
    -OutLog (Join-Path $Logs "flutter-win.log") `
    -ErrLog (Join-Path $Logs "flutter-win.err.log")

Start-Sleep -Seconds 12

Write-Host ""
Write-Host "Started:"
Write-Host "  API:      http://localhost:5092"
Write-Host "  Admin:    http://localhost:5173"
Write-Host "  Merchant: http://localhost:5174"
Write-Host ""
Write-Host "Logs: $Logs"
