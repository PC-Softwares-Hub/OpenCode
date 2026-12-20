#requires -version 5.1
$ErrorActionPreference = "Stop"

$PayloadSeed = "98d8a6ac9c314bbb891d34fa59d8f77ab6bb4d5be7e24b3fa4873a3ec7cc93da"
$PublicKeyB64 = "PFJTQUtleVZhbHVlPjxNb2R1bHVzPnlBdlNoY1c3UjFyZFljYjFRN3V5RnNBWkVxcHViZzRyMmtGRVJTLytadDYzcTJlN3ZYT2ZhSHFTVnlwcGVGMDB2Y2lsQ2d1ZUMzYUZaM0hYME1xN3h1RjNaakNMMjVpcG5nbjM3U2M1WHRJRkIxM0s3cTNRNEJRdTdRbmQ4OE44WUJPbmZnaVlxdjFwRU1DRFJiV21iMmFpNGlPaHdPNkxsWDJGM1hUYmRnVzJGWSsrUm9TK3lUY1d3Z0hNeTZlV2tsaG1OUXgvelpJZlkxMUVhbTVvWVdsNDJrV2tta2o1aUszNXRBajY4eVd6WlJGM21jbUpFbndndzh3bzdmWU51RkRwbW1aMENjNk1FM1RJYWxVNmMzbHdLR3VIRG5oWEYyeDJSSGd0RDdwUk4zVTNIOUlUb0RFTVNhNU4xc01SZDY5aXJ2eldtZG1qZzQyeGxkdzA2UkptdFJ1YjlBMUh2d2N6SDVrV3NkdWxqNlNsZmxEMEVGL1NQRnhZbmdwdmJIUTl3NXBxejVLNFZaOWpQY2dZZFNpN2JWTW8rcVI4YWE5UTdBbnhpb0lrZ0RENzYrS0RBZ1BqaFRDbGFCZkIrd01WdGV4amU0VHh5aE8xSDRURHB0Q3VyeWg1YUV1R2t1TUYzZHJxTFJZc2ROSU5tYW51Wm1PelRRZjBlMXdZL2h0c2Q2NFZKYlJrRE1CQWg3aHJ5ZnRCa3JIa3pRaklickZmWmtVK1F4dXN1WkNEZDBmMDVBNnZJRDJyMXQxdVBWdTVleVRDV0FFZk1FcnFBdWxySXV1Tmo2VkN3RVhkUkVERWhIcGpKTHJWcTFEbDh4OUNaeHlFY3VGWUd6cytXVHIzTlNOM0VFYzFac2Y3L2pzTEg5QXpNMG1LcWdaaldMc0k2ZzlFS01VPTwvTW9kdWx1cz48RXhwb25lbnQ+QVFBQjwvRXhwb25lbnQ+PC9SU0FLZXlWYWx1ZT4="
$PublicKeyFingerprint = "0758fff8596c8c21b1077130542e0b91adc7a403f451d313059c71b1743e33cd"

$root = Split-Path -Parent $PSScriptRoot
$manifest = Join-Path $root "firehawk.sha256"
$manifestSig = $manifest + ".sig"
$launcher = Join-Path $PSScriptRoot "firehawk.cmd"

function Get-Sha256HexBytes([byte[]]$Bytes) {
    $alg = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($alg.ComputeHash($Bytes))).Replace("-", "").ToLowerInvariant() }
    finally { $alg.Dispose() }
}
function Get-Sha256Hex([string]$Path) {
    return Get-Sha256HexBytes ([System.IO.File]::ReadAllBytes($Path))
}
function Fail-Integrity([string]$Message) {
    Write-Host ""
    Write-Host ("  [x] Firehawk integrity check failed: " + $Message) -ForegroundColor Red
    Write-Host "  Files were changed, damaged, or not signed with the Firehawk key." -ForegroundColor Red
    Write-Host "  Restore a clean copy. Refusing to run." -ForegroundColor Red
    Write-Host ""
    exit 1
}
function Test-Signature([byte[]]$Bytes, [string]$SigPath) {
    if (-not (Test-Path -LiteralPath $SigPath -PathType Leaf)) { return $false }
    try {
        $sig = [Convert]::FromBase64String([System.IO.File]::ReadAllText($SigPath))
        if (-not $sig -or $sig.Length -ne 512) { return $false }
        $rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider
        try {
            $rsa.FromXmlString([System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($PublicKeyB64)))
            return $rsa.VerifyData($Bytes, $sig, [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
        } finally { $rsa.Dispose() }
    } catch { return $false }
}
function Get-ExpectedLauncherText([string]$SealValue) {
    $verify = 'powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference=''Stop''; try { $m=$env:OPENCODE_FIREHAWK_MANIFEST; $b=[System.IO.File]::ReadAllBytes($m); $sha=[System.Security.Cryptography.SHA256]::Create(); $h=([System.BitConverter]::ToString($sha.ComputeHash($b))).Replace(''-'','''').ToLowerInvariant(); if($h -ne $env:OPENCODE_FIREHAWK_SEAL){exit 1}; $sig=[Convert]::FromBase64String([System.IO.File]::ReadAllText($m+''.sig'')); $rsa=New-Object System.Security.Cryptography.RSACryptoServiceProvider; $rsa.FromXmlString([System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($env:FH_PUBKEY_B64))); if(-not $rsa.VerifyData($b,$sig,[System.Security.Cryptography.HashAlgorithmName]::SHA256,[System.Security.Cryptography.RSASignaturePadding]::Pkcs1)){exit 1} } catch { exit 1 }"'
    $lines = @(
        '@echo off',
        'setlocal',
        'set "SCRIPT=%~dp0firehawk-core.ps1"',
        'set "MANIFEST=%~dp0..\firehawk.sha256"',
        'set "SIG=%MANIFEST%.sig"',
        'set "OPENCODE_FIREHAWK_MANIFEST=%MANIFEST%"',
        ('set "OPENCODE_FIREHAWK_SEAL=' + $SealValue + '"'),
        ('set "FH_PUBKEY_B64=' + $PublicKeyB64 + '"'),
        'if not exist "%SCRIPT%" goto broken',
        'if not exist "%MANIFEST%" goto broken',
        'if not exist "%SIG%" goto broken',
        $verify.TrimEnd(),
        'if errorlevel 1 goto broken',
        '',
        'where pwsh >nul 2>nul',
        'if not errorlevel 1 goto use_pwsh',
        '',
        'powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*',
        'exit /b %ERRORLEVEL%',
        '',
        ':use_pwsh',
        'pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*',
        'exit /b %ERRORLEVEL%',
        '',
        ':broken',
        'echo.',
        'echo   [x] Firehawk integrity check failed: files were changed, damaged, or not signed.',
        'echo   Restore a clean copy. Refusing to run.',
        'echo.',
        'exit /b 1'
    )
    return (($lines -join "`r`n") + "`r`n")
}

if ((Get-Sha256HexBytes ([System.Text.Encoding]::ASCII.GetBytes($PublicKeyB64))) -ne $PublicKeyFingerprint) { Fail-Integrity "embedded public key fingerprint mismatch." }
if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) { Fail-Integrity "firehawk.sha256 is missing." }
if (-not (Test-Path -LiteralPath $manifestSig -PathType Leaf)) { Fail-Integrity "firehawk.sha256.sig is missing." }
if (-not (Test-Path -LiteralPath $launcher -PathType Leaf)) { Fail-Integrity "firehawk.cmd is missing." }

$seal = $env:OPENCODE_FIREHAWK_SEAL
if (-not $seal) { Fail-Integrity "launcher seal missing (run through firehawk.cmd)." }
$manifestBytes = [System.IO.File]::ReadAllBytes($manifest)
$manifestHex = Get-Sha256HexBytes $manifestBytes
if ($manifestHex -ne $seal.Trim().ToLowerInvariant()) { Fail-Integrity "manifest hash mismatch (firehawk.sha256 was edited)." }
if (-not (Test-Signature $manifestBytes $manifestSig)) { Fail-Integrity "manifest signature is invalid (firehawk.sha256 or its signature was edited)." }

$manifestKey = ""
$manifestVersion = ""
$entries = @()
$magic = $false
$text = [System.Text.Encoding]::UTF8.GetString($manifestBytes)
if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }
foreach ($rawLine in ($text -split "\r?\n")) {
    $line = $rawLine.Trim()
    if (-not $line) { continue }
    if ($line.StartsWith("#")) {
        if ($line -match "^#\s*firehawk-manifest\s+v2\s*$") { $magic = $true }
        elseif ($line -match "^#\s*version\s+([0-9]+\.[0-9]+\.[0-9]+)\s*$") { $manifestVersion = $Matches[1] }
        elseif ($line -match "^#\s*key\s+([0-9a-fA-F]{64})\s*$") { $manifestKey = $Matches[1].ToLowerInvariant() }
        else { Fail-Integrity ("unknown manifest header: " + $line) }
        continue
    }
    if ($line -notmatch "^([0-9a-fA-F]{64})\s+(.+)$") { Fail-Integrity ("malformed manifest entry: " + $line) }
    $expected = $Matches[1].ToLowerInvariant()
    $rel = $Matches[2].Trim()
    $norm = ($rel -replace "/", "\")
    if (-not $rel -or [System.IO.Path]::IsPathRooted($rel) -or (($norm -match '(^|\\)\.\.(\\|$)') -and ($norm -ne '..\Firehawk-Fix.bat'))) {
        Fail-Integrity ("unsafe manifest path: " + $rel)
    }
    $entries += [pscustomobject]@{ Rel = $rel; Norm = $norm; Sha256 = $expected }
}
if (-not $magic) { Fail-Integrity "manifest header is missing." }
if (-not $manifestVersion) { Fail-Integrity "manifest version is missing." }
if (-not $manifestKey -or $manifestKey -ne $PublicKeyFingerprint) { Fail-Integrity "manifest was signed with an unexpected key." }
if ($entries.Count -eq 0) { Fail-Integrity "manifest lists no files." }

$seen = @{}
foreach ($entry in $entries) {
    $key = $entry.Norm.ToLowerInvariant()
    if ($seen.ContainsKey($key)) { Fail-Integrity ("duplicate manifest entry: " + $entry.Rel) }
    $seen[$key] = $true
    $path = Join-Path $root $entry.Norm
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Fail-Integrity ("file missing: " + $entry.Rel) }
    if ((Get-Sha256Hex $path) -ne $entry.Sha256) { Fail-Integrity ("file changed: " + $entry.Rel) }
}
$required = @("bin\core.dat", "bin\firehawk-core.ps1", "..\Firehawk-Fix.bat", "lib\db-tools.fhk", "lib\egress.fhk", "lib\identity.fhk", "lib\log-watch.fhk", "lib\model-switch.fhk", "lib\oc-info.fhk", "lib\proxy-bridge.fhk", "lib\proxy-health.fhk", "lib\session-reid.fhk")
foreach ($req in $required) {
    if (-not $seen.ContainsKey($req.ToLowerInvariant())) { Fail-Integrity ("required manifest entry missing: " + $req) }
}
$reserved = @("bin\firehawk.cmd", "firehawk.sha256", "firehawk.sha256.sig")
foreach ($name in $reserved) {
    if ($seen.ContainsKey($name)) { Fail-Integrity ("manifest must not list reserved file: " + $name) }
}

$cmdText = [System.IO.File]::ReadAllText($launcher)
$sealMatch = [regex]::Match($cmdText, 'OPENCODE_FIREHAWK_SEAL=([0-9a-fA-F]{64})')
$keyMatch = [regex]::Match($cmdText, 'FH_PUBKEY_B64=([A-Za-z0-9+/=]+)')
if (-not $sealMatch.Success -or $sealMatch.Groups[1].Value.ToLowerInvariant() -ne $manifestHex) { Fail-Integrity "launcher seal does not match the manifest." }
if (-not $keyMatch.Success -or $keyMatch.Groups[1].Value -ne $PublicKeyB64) { Fail-Integrity "launcher public key does not match." }
if ($cmdText -cne (Get-ExpectedLauncherText $manifestHex)) { Fail-Integrity "launcher was modified (firehawk.cmd)." }

$payloadPath = Join-Path $PSScriptRoot "core.dat"
try {
    $enc = [Convert]::FromBase64String([System.IO.File]::ReadAllText($payloadPath))
} catch {
    Fail-Integrity "core payload is not valid."
}
if (-not $enc -or $enc.Length -eq 0) { Fail-Integrity "core payload is empty." }

$sha = [System.Security.Cryptography.SHA256]::Create()
$seedPrefix = [System.Text.Encoding]::UTF8.GetBytes($PayloadSeed + ":")
$dec = New-Object byte[] $enc.Length
$offset = 0
$counter = 0
while ($offset -lt $enc.Length) {
    $counterBytes = [System.Text.Encoding]::UTF8.GetBytes([string]$counter)
    $buf = New-Object byte[] ($seedPrefix.Length + $counterBytes.Length)
    [Array]::Copy($seedPrefix, 0, $buf, 0, $seedPrefix.Length)
    [Array]::Copy($counterBytes, 0, $buf, $seedPrefix.Length, $counterBytes.Length)
    $block = $sha.ComputeHash($buf)
    $n = [Math]::Min($block.Length, $enc.Length - $offset)
    for ($i = 0; $i -lt $n; $i++) { $dec[$offset + $i] = $enc[$offset + $i] -bxor $block[$i] }
    $offset += $n
    $counter++
}

$code = [System.Text.Encoding]::UTF8.GetString($dec)
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("firehawk-" + [guid]::NewGuid().ToString("N") + ".ps1")
[System.IO.File]::WriteAllText($tmp, $code, (New-Object System.Text.UTF8Encoding($false)))

$env:OPENCODE_FIREHAWK_ROOT = $root
$env:OPENCODE_FIREHAWK_CORE = Join-Path $PSScriptRoot "firehawk-core.ps1"
$failed = $false
$global:FirehawkExitCode = 0
$ErrorActionPreference = "Continue"
try {
    & $tmp @args
} catch {
    Write-Host ""
    Write-Host ("  [x] Firehawk runtime error: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host ""
    $failed = $true
} finally {
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
}
$code = 0
if ($global:FirehawkExitCode) { $code = [int]$global:FirehawkExitCode }
if ($failed) { exit 1 }
if ($code -ne 0) { exit $code }
exit 0