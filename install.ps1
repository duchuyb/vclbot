# VCLbot Universal Windows 11 PowerShell Installer (v1.10.0)
# One-liner: irm https://raw.githubusercontent.com/duchuyb/vclbot/main/install.ps1 | iex
$ErrorActionPreference = "Stop"
$RepoSlug = if ($env:VCLBOT_REPO_SLUG) { $env:VCLBOT_REPO_SLUG } else { "duchuyb/vclbot" }
$InstallDir = if ($env:VCLBOT_INSTALL_DIR) { $env:VCLBOT_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA "vclbot" }
$BinDir = Join-Path $InstallDir "bin"
$Arch = if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") { "arm64" } else { "x86_64" }
$Plat = "windows-$Arch"

if ($env:VCLBOT_VERSION -and $env:VCLBOT_VERSION -ne "latest") {
    $ReqClean = $env:VCLBOT_VERSION.TrimStart("v", "V")
    if ([version]$ReqClean -lt [version]"1.10.0") {
        throw "[VCLbot Install Blocked] Releases <= v1.9.12 (requested: v$ReqClean) are retired and removed; install v1.10.0 or newer."
    }
}
$ApiUrl = "https://api.github.com/repos/$RepoSlug/releases/latest"
Write-Host "[VCLbot Install] Detecting platform: $Plat (fetching release from $RepoSlug)..."
$Rel = Invoke-RestMethod -Uri $ApiUrl -Headers @{ "Accept" = "application/vnd.github+json" }
$Tag = $Rel.tag_name
$VerNum = $Tag.TrimStart("v")
if ([version]$VerNum -lt [version]"1.10.0") {
    throw "[VCLbot Install Blocked] Releases <= v1.9.12 are retired and removed; install v1.10.0 or newer."
}
$ZipName = "vclbot-v$VerNum-$Plat.zip"
$DlUrl = "https://github.com/$RepoSlug/releases/download/$Tag/$ZipName"

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("vclbot-dl-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null
try {
    $ZipPath = Join-Path $TmpDir $ZipName
    $ShaPath = "$ZipPath.sha256"
    Write-Host "[VCLbot Install] Downloading $ZipName..."
    Invoke-WebRequest -Uri $DlUrl -OutFile $ZipPath
    Invoke-WebRequest -Uri "$DlUrl.sha256" -OutFile $ShaPath
    $ExpectedSha = ((Get-Content -Path $ShaPath -Raw).Trim() -split "\s+")[0].ToLower()
    $ActualSha = (Get-FileHash -Path $ZipPath -Algorithm SHA256).Hash.ToLower()
    if (-not $ExpectedSha -or $ActualSha -ne $ExpectedSha) {
        Remove-Item -Force $ZipPath -ErrorAction SilentlyContinue
        throw "SHA-256 verification failed for $ZipName (expected $ExpectedSha, got $ActualSha)."
    }
    Write-Host "[VCLbot Install] Verified archive SHA-256 checksum."
    Expand-Archive -Path $ZipPath -DestinationPath $TmpDir -Force
    $EngineFile = Get-ChildItem -Path $TmpDir -Recurse -Filter "vclbot-engine.exe" | Select-Object -First 1
    if (-not $EngineFile) { throw "Downloaded archive did not contain vclbot-engine.exe." }
    $SrcDir = $EngineFile.DirectoryName

    New-Item -ItemType Directory -Force -Path $InstallDir, $BinDir, (Join-Path $InstallDir "models"), (Join-Path $InstallDir "VCLfiles"), (Join-Path $InstallDir "state"), (Join-Path $InstallDir "cache\kv-cache") | Out-Null
    Copy-Item -Force (Join-Path $SrcDir "vclbot-engine.exe") (Join-Path $InstallDir "vclbot-engine.exe")
    Copy-Item -Force (Join-Path $SrcDir "vclbot_corpus.pack") (Join-Path $InstallDir "vclbot_corpus.pack")
    Copy-Item -Force (Join-Path $SrcDir "vclbot.cmd") (Join-Path $BinDir "vclbot.cmd")
    Copy-Item -Force (Join-Path $SrcDir "vclbot.ps1") (Join-Path $BinDir "vclbot.ps1")

    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($UserPath -notlike "*$BinDir*") {
        [Environment]::SetEnvironmentVariable("Path", "$BinDir;$UserPath", "User")
        $env:Path = "$BinDir;$env:Path"
        Write-Host "[OK] Added $BinDir to User PATH."
    }
    Write-Host "[OK] Installed VCLbot v$VerNum -> $BinDir\vclbot.cmd"
    Write-Host "     Next step (installs local llama-server.exe + Qwen3.5-4B-Q4_K_M.gguf): vclbot setup"
} finally {
    Remove-Item -Recurse -Force $TmpDir -ErrorAction SilentlyContinue
}
