#requires -version 5.1
$ErrorActionPreference = "Stop"

$PayloadSeed = "98d8a6ac9c314bbb891d34fa59d8f77ab6bb4d5be7e24b3fa4873a3ec7cc93da"
$PublicKeyB64 = "PFJTQUtleVZhbHVlPjxNb2R1bHVzPnlBdlNoY1c3UjFyZFljYjFRN3V5RnNBWkVxcHViZzRyMmtGRVJTLytadDYzcTJlN3ZYT2ZhSHFTVnlwcGVGMDB2Y2lsQ2d1ZUMzYUZaM0hYME1xN3h1RjNaakNMMjVpcG5nbjM3U2M1WHRJRkIxM0s3cTNRNEJRdTdRbmQ4OE44WUJPbmZnaVlxdjFwRU1DRFJiV21iMmFpNGlPaHdPNkxsWDJGM1hUYmRnVzJGWSsrUm9TK3lUY1d3Z0hNeTZlV2tsaG1OUXgvelpJZlkxMUVhbTVvWVdsNDJrV2tta2o1aUszNXRBajY4eVd6WlJGM21jbUpFbndndzh3bzdmWU51RkRwbW1aMENjNk1FM1RJYWxVNmMzbHdLR3VIRG5oWEYyeDJSSGd0RDdwUk4zVTNIOUlUb0RFTVNhNU4xc01SZDY5aXJ2eldtZG1qZzQyeGxkdzA2UkptdFJ1YjlBMUh2d2N6SDVrV3NkdWxqNlNsZmxEMEVGL1NQRnhZbmdwdmJIUTl3NXBxejVLNFZaOWpQY2dZZFNpN2JWTW8rcVI4YWE5UTdBbnhpb0lrZ0RENzYrS0RBZ1BqaFRDbGFCZkIrd01WdGV4amU0VHh5aE8xSDRURHB0Q3VyeWg1YUV1R2t1TUYzZHJxTFJZc2ROSU5tYW51Wm1PelRRZjBlMXdZL2h0c2Q2NFZKYlJrRE1CQWg3aHJ5ZnRCa3JIa3pRaklickZmWmtVK1F4dXN1WkNEZDBmMDVBNnZJRDJyMXQxdVBWdTVleVRDV0FFZk1FcnFBdWxySXV1Tmo2VkN3RVhkUkVERWhIcGpKTHJWcTFEbDh4OUNaeHlFY3VGWUd6cytXVHIzTlNOM0VFYzFac2Y3L2pzTEg5QXpNMG1LcWdaaldMc0k2ZzlFS01VPTwvTW9kdWx1cz48RXhwb25lbnQ+QVFBQjwvRXhwb25lbnQ+PC9SU0FLZXlWYWx1ZT4="
$PublicKeyFingerprint = "0758fff8596c8c21b1077130542e0b91adc7a403f451d313059c71b1743e33cd"
$script:LoaderArgs = @($args)
$script:RepairAttempted = $false
$script:UpdateHost = "raw.githubusercontent.com"
$script:UpdateBaseUrl = "https://raw.githubusercontent.com/PC-Softwares-Hub/OpenCode/main/Firehawk-OpenCode-Fix"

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
    if (-not $script:RepairAttempted) {
        $script:RepairAttempted = $true
        Write-Host ""
        Write-Host ("  [!] local integrity check failed: " + $Message) -ForegroundColor Yellow
        Write-Host "      syncing the signed copy from GitHub..." -ForegroundColor Yellow
        $repair = Invoke-FirehawkSelfRepair
        if ($repair.Ok) {
            Write-Host ("  [+] repaired: local copy now matches GitHub v" + $repair.Version + " (signature and hashes verified)") -ForegroundColor Green
            $loaderFile = Join-Path $PSScriptRoot "firehawk-core.ps1"
            $env:OPENCODE_FIREHAWK_SEAL = $repair.ManifestHex
            $env:OPENCODE_FIREHAWK_ROOT = $root
            $env:OPENCODE_FIREHAWK_CORE = $loaderFile
            $env:OPENCODE_FIREHAWK_REPAIR_NO_RETRY = "1"
            $relaunchArgs = @($script:LoaderArgs)
            $ErrorActionPreference = "Continue"
            & powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File $loaderFile @relaunchArgs
            exit $LASTEXITCODE
        }
        Write-Host ("  [x] auto-repair failed: " + $repair.Error) -ForegroundColor Red
    }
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
function Test-FirehawkVersionAtLeast113([string]$Version) {
    try { return ([version]$Version -ge [version]"1.1.3") } catch { return $false }
}

function Get-LegacyLauncherText([string]$SealValue) {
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

function Get-ExpectedLauncherText([string]$SealValue, [string]$Version = "1.1.3") {
    if (-not (Test-FirehawkVersionAtLeast113 $Version)) { return (Get-LegacyLauncherText $SealValue) }
    $headLines = @(
        '@echo off',
        'setlocal',
        'set "SCRIPT=%~dp0firehawk-core.ps1"',
        'set "MANIFEST=%~dp0..\firehawk.sha256"',
        'set "SIG=%MANIFEST%.sig"',
        'set "OPENCODE_FIREHAWK_MANIFEST=%MANIFEST%"',
        ('set "OPENCODE_FIREHAWK_SEAL=' + $SealValue + '"'),
        ('set "FH_PUBKEY_B64=' + $PublicKeyB64 + '"'),
        'if not exist "%SCRIPT%" goto broken',
        'where pwsh >nul 2>nul',
        'if not errorlevel 1 goto use_pwsh'
    )
    $suffixLines = @(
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
    $prefix = ($headLines -join "`r`n") + "`r`n"
    $pad = 2302 - [System.Text.Encoding]::ASCII.GetByteCount($prefix)
    if ($pad -lt 6) { throw "launcher template padding is invalid" }
    $prefix += ("rem " + ("-" * ($pad - 6)) + "`r`n")
    $suffix = ($suffixLines -join "`r`n") + "`r`n"
    $text = $prefix + $suffix
    if ([System.Text.Encoding]::ASCII.GetByteCount($text) -ne 2675) { throw "launcher template length is invalid" }
    return $text
}

function Test-RepairPublicIpv4([System.Net.IPAddress]$Address) {
    if (-not $Address) { return $false }
    if ($Address.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) { return $false }
    $b = $Address.GetAddressBytes()
    if ($b[0] -eq 0 -or $b[0] -eq 10 -or $b[0] -eq 127) { return $false }
    if ($b[0] -eq 100 -and $b[1] -ge 64 -and $b[1] -le 127) { return $false }
    if ($b[0] -eq 169 -and $b[1] -eq 254) { return $false }
    if ($b[0] -eq 172 -and $b[1] -ge 16 -and $b[1] -le 31) { return $false }
    if ($b[0] -eq 192 -and $b[1] -eq 0 -and $b[2] -eq 0) { return $false }
    if ($b[0] -eq 192 -and $b[1] -eq 0 -and $b[2] -eq 2) { return $false }
    if ($b[0] -eq 192 -and $b[1] -eq 88 -and $b[2] -eq 99) { return $false }
    if ($b[0] -eq 192 -and $b[1] -eq 168) { return $false }
    if ($b[0] -eq 198 -and ($b[1] -eq 18 -or $b[1] -eq 19)) { return $false }
    if ($b[0] -eq 198 -and $b[1] -eq 51 -and $b[2] -eq 100) { return $false }
    if ($b[0] -eq 203 -and $b[1] -eq 0 -and $b[2] -eq 113) { return $false }
    if ($b[0] -ge 224) { return $false }
    return $true
}

function Resolve-RepairIp {
    try { $addresses = [System.Net.Dns]::GetHostAddresses($script:UpdateHost) } catch { return "" }
    foreach ($address in $addresses) {
        if (Test-RepairPublicIpv4 $address) { return $address.IPAddressToString }
    }
    return ""
}

function Test-RepairUrl([string]$Url) {
    if (-not $Url) { return $false }
    if ($Url -notmatch '^[\x21-\x7e]+$') { return $false }
    try { $u = New-Object System.Uri($Url) } catch { return $false }
    if ($u.Scheme -ne "https") { return $false }
    if ($u.Host -ne $script:UpdateHost) { return $false }
    if ($u.Port -ne 443 -or -not $u.IsDefaultPort) { return $false }
    if ($u.UserInfo) { return $false }
    if ($u.Query -or $u.Fragment) { return $false }
    $path = $u.AbsolutePath
    if ($path -match '\.\.') { return $false }
    if ($path -notmatch '^/PC-Softwares-Hub/OpenCode/main/(Firehawk-OpenCode-Fix/[A-Za-z0-9._/-]+|Firehawk-Fix\.bat)$') { return $false }
    return $true
}

function Invoke-RepairDownload([string]$Url, [string]$OutFile) {
    if (-not (Test-RepairUrl $Url)) { return $false }
    $curl = Join-Path $env:SystemRoot "System32\curl.exe"
    if (-not (Test-Path -LiteralPath $curl -PathType Leaf)) { return $false }
    $ip = Resolve-RepairIp
    if (-not $ip) { return $false }
    $dir = Split-Path -Parent $OutFile
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue
    $connectHost = $script:UpdateHost + ":443:" + $ip
    $savedEap = $ErrorActionPreference
    $curlCode = -1
    try {
        $ErrorActionPreference = "Continue"
        $null = & $curl -q --noproxy "*" --proto "=https" --tlsv1.2 --location --max-redirs 0 --resolve $connectHost --connect-timeout 6 --max-time 30 -fsS -o $OutFile $Url 2>$null
        $curlCode = $LASTEXITCODE
    } catch {
        $curlCode = -1
    } finally {
        $ErrorActionPreference = $savedEap
    }
    if ($curlCode -eq 0 -and (Test-Path -LiteralPath $OutFile -PathType Leaf)) { return $true }
    Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue
    return $false
}

function Get-RepairRemoteUrl([string]$RelativePath) {
    $rel = ($RelativePath -replace "\\", "/")
    if ($rel -eq "../Firehawk-Fix.bat") { $url = "https://" + $script:UpdateHost + "/PC-Softwares-Hub/OpenCode/main/Firehawk-Fix.bat" }
    else {
        $rel = $rel -replace '^\./', ''
        if ($rel -notmatch '^(bin|lib)/[A-Za-z0-9._/-]+$') { return "" }
        if ($rel -match '(^|/)\.\.(/|$)') { return "" }
        $url = $script:UpdateBaseUrl + "/" + $rel
    }
    if (-not (Test-RepairUrl $url)) { return "" }
    return $url
}

function Read-RepairManifest([byte[]]$Bytes) {
    $result = [pscustomobject]@{ Ok = $false; Version = ""; Key = ""; Files = @(); Error = "" }
    try {
        $text = [System.Text.Encoding]::UTF8.GetString($Bytes)
        if ($text.Length -gt 0 -and $text[0] -eq [char]0xFEFF) { $text = $text.Substring(1) }
        $magic = $false
        $version = ""
        $key = ""
        $files = @()
        $seen = @{}
        $reserved = @("bin\firehawk.cmd", "firehawk.sha256", "firehawk.sha256.sig")
        foreach ($rawLine in ($text -split "\r?\n")) {
            $line = $rawLine.Trim()
            if (-not $line) { continue }
            if ($line.StartsWith("#")) {
                if ($line -match "^#\s*firehawk-manifest\s+v2\s*$") { $magic = $true }
                elseif ($line -match "^#\s*version\s+([0-9]+\.[0-9]+\.[0-9]+)\s*$") { $version = $Matches[1] }
                elseif ($line -match "^#\s*key\s+([0-9a-fA-F]{64})\s*$") { $key = $Matches[1].ToLowerInvariant() }
                else { throw ("unknown manifest header: " + $line) }
                continue
            }
            if ($line -notmatch "^([0-9a-fA-F]{64})\s+(.+)$") { throw ("malformed manifest entry: " + $line) }
            $hash = $Matches[1].ToLowerInvariant()
            $rel = $Matches[2].Trim()
            $norm = ($rel -replace "/", "\")
            if (-not $rel -or [System.IO.Path]::IsPathRooted($rel) -or (($norm -match '(^|\\)\.\.(\\|$)') -and ($norm -ne '..\Firehawk-Fix.bat'))) {
                throw ("unsafe manifest path: " + $rel)
            }
            $keyName = $norm.ToLowerInvariant()
            if ($reserved -contains $keyName) { throw ("reserved manifest entry: " + $rel) }
            if ($seen.ContainsKey($keyName)) { throw ("duplicate manifest entry: " + $rel) }
            $seen[$keyName] = $true
            $files += [pscustomobject]@{ Path = $rel; Norm = $norm; Sha256 = $hash }
        }
        if (-not $magic) { throw "manifest header is missing" }
        if (-not $version) { throw "manifest version is missing" }
        if (-not $key) { throw "manifest key pin is missing" }
        if ($files.Count -eq 0) { throw "manifest lists no files" }
        $required = @("bin\core.dat", "bin\firehawk-core.ps1", "..\Firehawk-Fix.bat", "lib\db-tools.fhk", "lib\egress.fhk", "lib\identity.fhk", "lib\log-watch.fhk", "lib\model-switch.fhk", "lib\oc-info.fhk", "lib\proxy-bridge.fhk", "lib\proxy-health.fhk", "lib\session-reid.fhk")
        foreach ($req in $required) {
            if (-not $seen.ContainsKey($req.ToLowerInvariant())) { throw ("required manifest entry missing: " + $req) }
        }
        $result.Ok = $true
        $result.Version = $version
        $result.Key = $key
        $result.Files = $files
    } catch {
        $result.Error = $_.Exception.Message
    }
    return $result
}

function Invoke-FirehawkSelfRepair {
    $result = [pscustomobject]@{ Ok = $false; Version = ""; ManifestHex = ""; Error = "" }
    if ($env:OPENCODE_FIREHAWK_REPAIR_NO_RETRY -eq "1") { $result.Error = "auto-repair already ran once"; return $result }
    try {
        $fpSha = [System.Security.Cryptography.SHA256]::Create()
        try { $computedFp = ([System.BitConverter]::ToString($fpSha.ComputeHash([System.Text.Encoding]::ASCII.GetBytes($PublicKeyB64)))).Replace("-", "").ToLowerInvariant() } finally { $fpSha.Dispose() }
        if ($computedFp -ne $PublicKeyFingerprint) { $result.Error = "embedded public key is invalid"; return $result }
        $curl = Join-Path $env:SystemRoot "System32\curl.exe"
        if (-not (Test-Path -LiteralPath $curl -PathType Leaf)) { $result.Error = "System32 curl.exe is missing"; return $result }
        $stage = Join-Path ([System.IO.Path]::GetTempPath()) ("firehawk-repair-" + [guid]::NewGuid().ToString("N"))
        $stageKit = Join-Path $stage "Firehawk-OpenCode-Fix"
        try {
            New-Item -ItemType Directory -Force -Path $stageKit | Out-Null
            $remoteManifest = Join-Path $stageKit "firehawk.sha256"
            $remoteSig = $remoteManifest + ".sig"
            if (-not (Invoke-RepairDownload ($script:UpdateBaseUrl + "/firehawk.sha256") $remoteManifest)) { $result.Error = "could not download signed manifest from GitHub"; return $result }
            if (-not (Invoke-RepairDownload ($script:UpdateBaseUrl + "/firehawk.sha256.sig") $remoteSig)) { $result.Error = "could not download manifest signature from GitHub"; return $result }
            $mBytes = [System.IO.File]::ReadAllBytes($remoteManifest)
            $mHex = Get-Sha256HexBytes $mBytes
            if (-not (Test-Signature $mBytes $remoteSig)) { $result.Error = "remote manifest signature is invalid"; return $result }
            $parsed = Read-RepairManifest $mBytes
            if (-not $parsed.Ok) { $result.Error = ("remote manifest invalid: " + $parsed.Error); return $result }
            if ($parsed.Key -ne $PublicKeyFingerprint) { $result.Error = "remote manifest was signed with an unexpected key"; return $result }
            $stageRootFull = [System.IO.Path]::GetFullPath($stage).TrimEnd("\") + "\"
            foreach ($entry in @($parsed.Files)) {
                $stageFile = [System.IO.Path]::GetFullPath((Join-Path $stageKit $entry.Norm))
                if (-not $stageFile.StartsWith($stageRootFull, [System.StringComparison]::OrdinalIgnoreCase)) { $result.Error = ("unsafe repair path: " + $entry.Path); return $result }
                $url = Get-RepairRemoteUrl $entry.Norm
                if (-not $url) { $result.Error = ("unsafe repair URL for: " + $entry.Path); return $result }
                if (-not (Invoke-RepairDownload $url $stageFile)) { $result.Error = ("repair download failed: " + $entry.Path); return $result }
                if ((Get-Sha256Hex $stageFile) -ne $entry.Sha256) { $result.Error = ("repair hash mismatch: " + $entry.Path); return $result }
            }
            $stagedCmd = Join-Path $stageKit "bin\firehawk.cmd"
            [System.IO.File]::WriteAllText($stagedCmd, (Get-ExpectedLauncherText $mHex $parsed.Version), (New-Object System.Text.UTF8Encoding($false)))

            $livePlan = @()
            $livePlan += [pscustomobject]@{ Src = $remoteManifest; Dst = [System.IO.Path]::GetFullPath((Join-Path $root "firehawk.sha256")) }
            $livePlan += [pscustomobject]@{ Src = $remoteSig; Dst = [System.IO.Path]::GetFullPath((Join-Path $root "firehawk.sha256.sig")) }
            foreach ($entry in @($parsed.Files)) {
                $livePlan += [pscustomobject]@{ Src = [System.IO.Path]::GetFullPath((Join-Path $stageKit $entry.Norm)); Dst = [System.IO.Path]::GetFullPath((Join-Path $root $entry.Norm)) }
            }
            $livePlan += [pscustomobject]@{ Src = $stagedCmd; Dst = [System.IO.Path]::GetFullPath((Join-Path $root "bin\firehawk.cmd")) }

            $backupRoot = Join-Path $stage "backup"
            $records = @()
            $idx = 0
            foreach ($item in $livePlan) {
                $idx++
                $backupFile = Join-Path $backupRoot ("f" + $idx)
                $existed = Test-Path -LiteralPath $item.Dst -PathType Leaf
                if ($existed) {
                    New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
                    Copy-Item -LiteralPath $item.Dst -Destination $backupFile -Force
                    (Get-Item -LiteralPath $backupFile -Force).Attributes = "Normal"
                }
                $records += [pscustomobject]@{ Dst = $item.Dst; Backup = $backupFile; Existed = $existed }
            }

            try {
                foreach ($item in $livePlan) {
                    if (Test-Path -LiteralPath $item.Dst) { (Get-Item -LiteralPath $item.Dst -Force).Attributes = "Normal" }
                    $parent = Split-Path -Parent $item.Dst
                    if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
                    [System.IO.File]::Copy($item.Src, $item.Dst, $true)
                }
                foreach ($item in $livePlan) { (Get-Item -LiteralPath $item.Dst -Force).Attributes = "ReadOnly" }
                $postManifestPath = Join-Path $root "firehawk.sha256"
                $postBytes = [System.IO.File]::ReadAllBytes($postManifestPath)
                if ((Get-Sha256HexBytes $postBytes) -ne $mHex) { throw "manifest verification failed" }
                if (-not (Test-Signature $postBytes ($postManifestPath + ".sig"))) { throw "signature verification failed" }
                foreach ($entry in @($parsed.Files)) {
                    if ((Get-Sha256Hex ([System.IO.Path]::GetFullPath((Join-Path $root $entry.Norm)))) -ne $entry.Sha256) { throw ("file verification failed: " + $entry.Path) }
                }
                if ([System.IO.File]::ReadAllText((Join-Path $root "bin\firehawk.cmd")) -cne (Get-ExpectedLauncherText $mHex $parsed.Version)) { throw "launcher verification failed" }
            } catch {
                $reason = $_.Exception.Message
                foreach ($rec in $records) {
                    try {
                        if ($rec.Existed) {
                            if (Test-Path -LiteralPath $rec.Dst) { (Get-Item -LiteralPath $rec.Dst -Force).Attributes = "Normal" }
                            [System.IO.File]::Copy($rec.Backup, $rec.Dst, $true)
                            (Get-Item -LiteralPath $rec.Dst -Force).Attributes = "ReadOnly"
                        } else {
                            if (Test-Path -LiteralPath $rec.Dst) {
                                (Get-Item -LiteralPath $rec.Dst -Force).Attributes = "Normal"
                                Remove-Item -LiteralPath $rec.Dst -Force
                            }
                        }
                    } catch { }
                }
                $result.Error = ("repair failed and was rolled back: " + $reason)
                return $result
            }
            $result.Ok = $true
            $result.Version = $parsed.Version
            $result.ManifestHex = $mHex
            return $result
        } finally {
            try {
                Get-ChildItem -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Attributes = if ($_.PSIsContainer) { "Directory" } else { "Normal" } } catch { } }
                Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
            } catch { }
        }
    } catch {
        $result.Error = $_.Exception.Message
        return $result
    }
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
$expectedCmd = Get-ExpectedLauncherText $manifestHex $manifestVersion
if ($cmdText -cne $expectedCmd) {
    if ($cmdText -ceq (Get-LegacyLauncherText $manifestHex)) {
        try {
            if (Test-Path -LiteralPath $launcher) { (Get-Item -LiteralPath $launcher -Force).Attributes = "Normal" }
            [System.IO.File]::WriteAllText($launcher, $expectedCmd, (New-Object System.Text.UTF8Encoding($false)))
            (Get-Item -LiteralPath $launcher -Force).Attributes = "ReadOnly"
        } catch {
            Fail-Integrity "could not upgrade launcher (firehawk.cmd)."
        }
    } else {
        Fail-Integrity "launcher was modified (firehawk.cmd)."
    }
}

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