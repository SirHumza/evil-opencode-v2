# evil-opencode-v2 installer for Windows
# Usage: irm https://raw.githubusercontent.com/SirHumza/evil-opencode-v2/evil/install.ps1 | iex
# Env: VERSION=v2.4.5-evil.1  EVIL_OPENCODE_DIR=$env:LOCALAPPDATA\evil-opencode

$ErrorActionPreference = "Stop"
$Repo = "SirHumza/evil-opencode-v2"
$Version = if ($env:VERSION) { $env:VERSION } else { "latest" }
$Dir = if ($env:EVIL_OPENCODE_DIR) { $env:EVIL_OPENCODE_DIR } else { Join-Path $env:LOCALAPPDATA "evil-opencode" }

$arch = switch ($env:PROCESSOR_ARCHITECTURE) {
  "ARM64" { "arm64" }
  default { "x64" }
}
$target = "windows-$arch"

$api = if ($Version -eq "latest") {
  "https://api.github.com/repos/$Repo/releases/latest"
} else {
  $tag = if ($Version.StartsWith("v")) { $Version } else { "v$Version" }
  "https://api.github.com/repos/$Repo/releases/tags/$tag"
}

Write-Host "resolving $Repo $Version ($target)"
$release = Invoke-RestMethod -Uri $api -Headers @{ "User-Agent" = "evil-opencode-installer" }
$asset = $release.assets | Where-Object { $_.name -eq "opencode-cli-$target.zip" } | Select-Object -First 1
if (-not $asset) { throw "no CLI build for $target in that release" }

$tmp = Join-Path $env:TEMP ("evil-opencode-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
  $zip = Join-Path $tmp "opencode.zip"
  Write-Host "downloading $($asset.browser_download_url)"
  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing

  $sumsUrl = $asset.browser_download_url.Substring(0, $asset.browser_download_url.LastIndexOf("/") + 1) + "SHA256SUMS"
  try {
    $sums = Invoke-RestMethod -Uri $sumsUrl -Headers @{ "User-Agent" = "evil-opencode-installer" }
    $line = ($sums -split "`n" | Where-Object { $_ -match "opencode-cli-$target\.zip$" } | Select-Object -First 1)
    if ($line) {
      $expected = ($line -split "\s+")[0]
      $actual = (Get-FileHash -Algorithm SHA256 -Path $zip).Hash
      if ($actual -ne $expected.ToUpper()) { throw "checksum mismatch for opencode-cli-$target.zip" }
      Write-Host "checksum verified"
    }
  } catch {
    if ($_.Exception.Message -like "checksum mismatch*") { throw }
    Write-Host "checksum file unavailable, skipping verification"
  }

  Expand-Archive -Path $zip -DestinationPath $tmp -Force
  $bin = Get-ChildItem -Path $tmp -Recurse -Filter "opencode.exe" | Select-Object -First 1
  if (-not $bin) { throw "archive did not contain opencode.exe" }

  $binDir = Join-Path $Dir "bin"
  New-Item -ItemType Directory -Path $binDir -Force | Out-Null
  Copy-Item $bin.FullName (Join-Path $binDir "opencode.exe") -Force
  Copy-Item $bin.FullName (Join-Path $binDir "evilopencode.exe") -Force

  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  if ($userPath -notlike "*$binDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$userPath;$binDir", "User")
    Write-Host "added $binDir to your user PATH (restart the terminal)"
  }
  & (Join-Path $binDir "opencode.exe") --version
  Write-Host "installed at $(Join-Path $binDir 'opencode.exe')"
} finally {
  Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
