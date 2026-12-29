$ErrorActionPreference = 'Stop'
$installer = Join-Path $PSScriptRoot '..\install.ps1'
$work = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$bin = Join-Path $work 'test bin'
$exe = Join-Path $bin 'ipto-network.exe'
$fixture = Join-Path $work 'fixture'
$expectedAsset = 'ipto-network-x86_64-pc-windows-msvc.exe'
$tag = 'v0.1.0'
$mode = 'ok'
$LASTEXITCODE = 0

function curl.exe {
    $out = $args[[array]::IndexOf($args, '--output') + 1]
    $name = Split-Path $out -Leaf
    if ($args[-1] -cne "https://github.com/ipto-ai/ipto-network/releases/download/$tag/$name") {
        throw "Unexpected URL: $($args[-1])"
    }
    if ($name -ceq $expectedAsset) {
        if ($mode -eq 'missing') { return '404' }
        if ($mode -eq 'error') { return '500' }
        Copy-Item $fixture $out
        if ($mode -eq 'corrupt') { Set-Content $out 'corrupt' }
    } elseif ($name -ceq 'SHA256SUMS') {
        if ($mode -eq 'nohash') { return '404' }
        $line = "$( (Get-FileHash $fixture).Hash.ToLowerInvariant() )  $expectedAsset"
        Set-Content $out $line
        if ($mode -eq 'duplicate') { Add-Content $out $line }
    } else { throw "Unexpected file: $name" }
    return '200'
}

function cargo {
    $root = $args[7]
    if (($args -join ' ') -cne "install --git https://github.com/ipto-ai/ipto-network --locked --tag $tag --root $root --bin ipto-network ipto-network") {
        throw "Unexpected cargo arguments: $args"
    }
    New-Item -ItemType Directory -Path "$root\bin" -Force | Out-Null
    Set-Content "$root\bin\ipto-network.exe" 'source'
}

New-Item -ItemType Directory -Path $work | Out-Null
try {
    Set-Content $fixture 'verified'
    & $installer -BinDir $bin
    if ((Get-Content $exe) -ne 'verified') { throw 'Binary mismatch' }
    Set-Content $exe 'original'
    foreach ($mode in 'corrupt','duplicate','nohash','error','missing') {
        $failed = $false
        try { & $installer -BinDir $bin -FallbackToSource:($mode -ne 'missing') }
        catch { $failed = $true }
        if (!$failed -or (Get-Content $exe) -ne 'original') { throw "Unsafe install: $mode" }
    }
    $mode = 'missing'
    & $installer -BinDir $bin -FallbackToSource
    if ((Get-Content $exe) -ne 'source') { throw 'Fallback failed' }
    Remove-Item $exe
    $tag = 'v1.2.3'
    & $installer -BinDir $bin -Version $tag -Source
    if ((Get-Content $exe) -ne 'source') { throw 'Source install failed' }
    Write-Host 'Windows installer tests passed'
} finally {
    Remove-Item -Recurse -Force $work
}
