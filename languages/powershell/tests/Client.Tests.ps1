$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\IptoNetwork.psd1" -Force

function Check-Call($Result, [string[]]$Expected) {
    if ($Result.environment -cne 'offline' -or $Result.arguments.Count -ne $Expected.Count) {
        throw "Unexpected environment or argument count for $Expected"
    }
    for ($i = 0; $i -lt $Expected.Count; $i++) {
        if ($Result.arguments[$i] -cne $Expected[$i]) { throw "Argument $i changed for $Expected" }
    }
}

function Check-Error([scriptblock]$Call, $Pattern) {
    try { & $Call } catch {
        if ($_.Exception.Message -notmatch $Pattern -or $_.Exception.Message.Length -gt 1200) { throw }
        return
    }
    throw "Expected error: $Pattern"
}

$oldPath = $env:PATH
$oldEnv = $env:IPTO_NETWORK_ENV
$root = New-Item -ItemType Directory -Path "$PSScriptRoot\fake-$([guid]::NewGuid())"
try {
    $compiler = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
    & $compiler /nologo /r:System.Web.Extensions.dll "/out:$root\ipto-network.exe" "$PSScriptRoot\Fake.cs"
    if ($LASTEXITCODE) { throw 'Fake compilation failed' }
    $env:PATH = $root.FullName
    $env:IPTO_NETWORK_ENV = 'offline'
    $client = New-IptoNetworkClient
    foreach ($name in 'me profile listings requests responses drives offers orders logout'.Split(' ')) {
        Check-Call $client.$name() @($name)
    }
    $file = 'a b; $(echo injected) & \"quoted" --confirm\'
    Check-Call $client.Request($file) @('request', $file)
    Check-Call $client.Draft($file) @('draft', $file)
    Check-Call $client.Draft($file, $true) @('draft', $file, '--confirm')
    Check-Call $client.Submit('id', 'time') @('submit', 'id', '--updated-at', 'time')
    Check-Call $client.Submit('id', 'time', $true) @('submit', 'id', '--updated-at', 'time', '--confirm')
    Check-Call $client.Respond('id', $file) @('respond', 'id', $file)
    Check-Call $client.Respond('id', $file, $true) @('respond', 'id', $file, '--confirm')
    Check-Error { $client.Draft('--confirm') } 'leading dash'
    Check-Error { $client.Submit('id', '--confirm') } 'leading dash'
    Check-Error { $client.Respond('--confirm', 'file') } 'leading dash'
    Check-Error { $client.Draft('file', 'false') } 'boolean'
    Check-Error { $client.Submit('id', 'time', 1) } 'boolean'
    Check-Error { $client.Respond('id', 'file', 'true') } 'boolean'
    Check-Error { $client.Request('invalid') } 'Invalid JSON'
    Check-Error { $client.Request('fail') } '7.*failure'
    if ($client.Request('empty').Length -ne 0 -or $client.Request('single') -isnot [array]) {
        throw 'JSON arrays were unwrapped'
    }
    'PowerShell offline tests passed'
} finally {
    $env:PATH = $oldPath
    $env:IPTO_NETWORK_ENV = $oldEnv
    Remove-Item -LiteralPath $root.FullName -Recurse -Force
}
