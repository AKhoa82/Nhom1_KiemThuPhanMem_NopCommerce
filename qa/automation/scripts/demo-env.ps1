# T15 demo helper: set QA_* variables for the current PowerShell session.
# Usage (dot-source so the variables stay in your terminal):
#   cd qa/automation
#   . ./scripts/demo-env.ps1
# Works with Windows PowerShell 5.1 and PowerShell 7. Never prints secret values.
#
# Order of precedence for each variable:
#   1. value already set in the session
#   2. value from qa/automation/.env (git-ignored)
#   3. default below; QA_SQL_PASSWORD is read from the SQL container's SA_PASSWORD

$demoEnvPreviousEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$automationDir = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $automationDir '.env'

function Set-DemoVar([string]$Name, [string]$Value) {
    if ([string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($Name, 'Process')) -and
        -not [string]::IsNullOrWhiteSpace($Value)) {
        [Environment]::SetEnvironmentVariable($Name, $Value, 'Process')
    }
}

if (Test-Path $envFile) {
    foreach ($line in Get-Content $envFile) {
        if ($line -match '^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$') {
            Set-DemoVar $Matches[1] ($Matches[2].Trim().Trim('"').Trim("'"))
        }
    }
}

Set-DemoVar 'NOP_BASE_URL' 'http://localhost/'
Set-DemoVar 'QA_DB_CONTAINER' 'nopcommerce_mssql_server'
Set-DemoVar 'QA_STORE_CONTAINER' 'nopcommerce'
Set-DemoVar 'QA_DB_NAME' 'nopcommerce'
Set-DemoVar 'QA_CONFIGURABLE_PRODUCT_PATH' '/pw-shirt-variants'
Set-DemoVar 'QA_FIXTURE_VERSION' 'S2-ADV-CART-AUTO-v1'
Set-DemoVar 'QA_CHECKOUT_MODE' 'MultiStep'
Set-DemoVar 'QA_BILLING_EMAIL' 'qa.guest.demo@example.test'

if ([string]::IsNullOrWhiteSpace($env:QA_SQL_PASSWORD)) {
    try {
        $sa = docker exec $env:QA_DB_CONTAINER printenv SA_PASSWORD 2>$null
        if ($LASTEXITCODE -eq 0 -and $sa) { $env:QA_SQL_PASSWORD = "$sa".Trim() }
    } catch { }
}

$missing = @()
foreach ($name in 'QA_SQL_PASSWORD', 'QA_REGISTERED_EMAIL', 'QA_REGISTERED_PASSWORD', 'QA_BILLING_EMAIL') {
    if ([string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name, 'Process'))) { $missing += $name }
}

$sqlOk = $false
if ($env:QA_SQL_PASSWORD) {
    $probe = docker exec -e "SQLCMDPASSWORD=$($env:QA_SQL_PASSWORD)" $env:QA_DB_CONTAINER `
        /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -d $env:QA_DB_NAME -h -1 -Q 'SET NOCOUNT ON; SELECT 1' 2>$null
    $sqlOk = ($LASTEXITCODE -eq 0 -and "$probe".Trim() -eq '1')
}

$http = 'unreachable'
try {
    $r = Invoke-WebRequest -Uri ($env:NOP_BASE_URL.TrimEnd('/') + '/cart') -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 30 -ErrorAction Stop
    $http = "$($r.StatusCode)"
} catch {
    if ($_.Exception.Response) { $http = [int]$_.Exception.Response.StatusCode }
}

$registered = if ($env:QA_REGISTERED_EMAIL) { ($env:QA_REGISTERED_EMAIL -replace '^(.{0,8}).*@', '$1...@') } else { '<missing>' }
Write-Host "DEMO_ENV|base=$($env:NOP_BASE_URL)|cart_http=$http|sql_login=$sqlOk|registered=$registered|missing=$($missing -join ',')"
if ($http -ne '200') { Write-Warning 'Storefront /cart did not return 200. Start containers (docker start nopcommerce_mssql_server; docker start nopcommerce) and wait 1-2 minutes.' }
if (-not $sqlOk) { Write-Warning 'SQL login failed. Set $env:QA_SQL_PASSWORD to the password that works for this database, or use the fallback plan in docs/demo-runbook.md.' }
if ($missing.Count -gt 0) { Write-Warning "Set the missing variables before running tests: $($missing -join ', ')" }
$ErrorActionPreference = $demoEnvPreviousEap
