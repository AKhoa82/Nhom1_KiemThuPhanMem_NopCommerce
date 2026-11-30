param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9-]+$')]
    [string]$Member
)

$ErrorActionPreference = 'Stop'
$automationDir = Split-Path -Parent $PSScriptRoot
Set-Location $automationDir

$env:QA_FIXTURE_VERSION = 'S2-ADV-CART-AUTO-v1'
. (Join-Path $PSScriptRoot 'demo-env.ps1')

$required = @('QA_SQL_PASSWORD', 'QA_REGISTERED_EMAIL', 'QA_REGISTERED_PASSWORD', 'QA_BILLING_EMAIL')
$missing = @($required | Where-Object { [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($_, 'Process')) })
if ($missing.Count -gt 0) {
    throw "Missing required environment variables: $($missing -join ', ')"
}

$root = Join-Path $automationDir "reports/t15-member-$Member"
$artifactRoot = Join-Path $automationDir "artifacts/t15-member-$Member"

$env:QA_REPORT_DIR = Join-Path $root 'offline'
$env:QA_ARTIFACT_DIR = Join-Path $artifactRoot 'offline'
& npm.cmd run test:offline
if ($LASTEXITCODE -ne 0) { throw "test:offline failed with exit code $LASTEXITCODE" }

[xml]$offline = Get-Content (Join-Path $env:QA_REPORT_DIR 'junit.xml') -Raw
if ([int]$offline.testsuites.tests -ne 8 -or
    [int]$offline.testsuites.failures -ne 0 -or
    [int]$offline.testsuites.skipped -ne 0 -or
    [int]$offline.testsuites.errors -ne 0) {
    throw 'Offline JUnit is not exactly 8 Pass, 0 Fail, 0 Skip, 0 Error.'
}

$env:QA_REPORT_DIR = Join-Path $root 'pw001'
$env:QA_ARTIFACT_DIR = Join-Path $artifactRoot 'pw001'
& npm.cmd run test:case -- 'PW-001\b'
if ($LASTEXITCODE -ne 0) { throw "PW-001 failed with exit code $LASTEXITCODE" }

[xml]$pw = Get-Content (Join-Path $env:QA_REPORT_DIR 'junit.xml') -Raw
if ([int]$pw.testsuites.tests -ne 1 -or
    [int]$pw.testsuites.failures -ne 0 -or
    [int]$pw.testsuites.skipped -ne 0 -or
    [int]$pw.testsuites.errors -ne 0) {
    throw 'PW-001 JUnit is not exactly 1 Pass, 0 Fail, 0 Skip, 0 Error.'
}

$manifest = Get-Content (Join-Path $env:QA_REPORT_DIR 'run-manifest.json') -Raw | ConvertFrom-Json
$receipt = [ordered]@{
    member = $Member
    completedAt = (Get-Date).ToString('o')
    sourceCommit = $manifest.sourceCommit
    runId = $manifest.runId
    fixtureVersion = $manifest.fixtureVersion
    checkoutMode = $manifest.checkoutMode
    offline = [ordered]@{ tests = 8; passed = 8; failed = 0; skipped = 0 }
    pw001 = [ordered]@{ tests = 1; passed = 1; failed = 0; skipped = 0 }
    report = (Join-Path $env:QA_REPORT_DIR 'html/index.html')
}

$receiptPath = Join-Path $root 'member-rehearsal.json'
$receipt | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $receiptPath -Encoding UTF8
Write-Host "MEMBER_REHEARSAL|member=$Member|run_id=$($manifest.runId)|sha=$($manifest.sourceCommit)|offline=8/8|pw001=1/1|receipt=$receiptPath"
