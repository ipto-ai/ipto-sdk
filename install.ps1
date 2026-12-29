[CmdletBinding()]
param(
    [ValidatePattern('\A(?-i:v)[0-9]+\.[0-9]+\.[0-9]+\z')]
    [string]$Version = 'v0.1.0',
    [ValidateNotNullOrEmpty()]
    [string]$BinDir = (Join-Path $HOME '.local\bin'),
    [switch]$Source,
    [switch]$FallbackToSource
)
$ErrorActionPreference = 'Stop'
$repo = 'https://github.com/ipto-ai/ipto-network'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())

function Receive-Asset([string]$Name) {
    $status = curl.exe --disable --proto '=https' --proto-redir '=https' --silent --show-error `
        --location --output (Join-Path $tmp $Name) --write-out '%{http_code}' `
        "$repo/releases/download/$Version/$Name"
    if ($LASTEXITCODE -ne 0) { throw "Download failed: $Name" }
    return $status
}

New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $build = $Source.IsPresent
    if (!$build) {
        $arch = $env:PROCESSOR_ARCHITEW6432
        if (!$arch) { $arch = $env:PROCESSOR_ARCHITECTURE }
        if ($arch -ne 'AMD64') {
            if (!$FallbackToSource) { throw 'Unsupported architecture; try -Source' }
            $build = $true
        } else {
            $asset = 'ipto-network-x86_64-pc-windows-msvc.exe'
            $status = Receive-Asset $asset
            if ($status -eq '404' -and $FallbackToSource) {
                $build = $true
            } elseif ($status -ne '200') {
                throw "${asset}: HTTP $status"
            }
        }
    }
    if ($build) {
        $root = Join-Path $tmp 'build'
        cargo install --git $repo --locked --tag $Version --root $root --bin ipto-network ipto-network
        if ($LASTEXITCODE -ne 0) { throw 'Cargo install failed' }
        $binary = Join-Path $root 'bin\ipto-network.exe'
    } else {
        $status = Receive-Asset 'SHA256SUMS'
        if ($status -ne '200') { throw "SHA256SUMS: HTTP $status" }
        $binary = Join-Path $tmp $asset
        $hash = (Get-FileHash -LiteralPath $binary -Algorithm SHA256).Hash
        $pattern = '^([0-9a-f]{64})  ' + [regex]::Escape($asset) + '$'
        $entries = @(Get-Content -LiteralPath (Join-Path $tmp 'SHA256SUMS') |
            Where-Object { $_ -match $pattern })
        if ($entries.Count -ne 1 -or $entries[0].Substring(0,64) -ne $hash) {
            throw "SHA-256 verification failed for $asset"
        }
    }
    [IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($BinDir)) | Out-Null
    $dest = Join-Path $BinDir 'ipto-network.exe'
    if (Test-Path -LiteralPath $dest) {
        $item = Get-Item -Force -LiteralPath $dest
        if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Refusing to overwrite directory or link: $dest"
        }
    }
    Copy-Item -LiteralPath $binary -Destination $dest -Force
    Write-Host "Installed $Version to $dest"
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
