Set-StrictMode -Version Latest

function Invoke-IptoNetwork {
    param([string]$Command, [object[]]$Values = @(), [object]$Confirm = $false)

    if ($Confirm -isnot [bool]) { throw 'confirm must be a boolean' }
    $arguments = @($Command)
    foreach ($value in $Values) {
        if ($value -isnot [string] -or !$value.Length -or $value.StartsWith('-') -or $value.Contains([char]0)) {
            throw 'Expected a nonempty string without NUL or a leading dash'
        }
        if ($Command -eq 'submit' -and $arguments.Count -eq 2) {
            $arguments += '--updated-at'
        }
        $arguments += $value
    }
    if ($Confirm) { $arguments += '--confirm' }

    $name = if ($env:OS -eq 'Windows_NT') { 'ipto-network.exe' } else { 'ipto-network' }
    $binary = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$binary) { throw 'Cannot find ipto-network on PATH' }
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $binary.Source
    $info.WorkingDirectory = $ExecutionContext.SessionState.Path.CurrentFileSystemLocation.Path
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = [Text.Encoding]::UTF8
    $info.StandardErrorEncoding = [Text.Encoding]::UTF8
    if ($info.PSObject.Properties['ArgumentList']) {
        foreach ($argument in $arguments) { $info.ArgumentList.Add($argument) }
    } else {
        # .NET Framework only accepts the Windows command line. Double backslashes
        # before embedded quotes and the closing quote, then escape embedded quotes.
        $quoted = foreach ($argument in $arguments) {
            '"' + (($argument -replace '(\\*)"', '$1$1\"') -replace '\\+\z', '$&$&') + '"'
        }
        $info.Arguments = $quoted -join ' '
    }

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $info
    try {
        try { [void]$process.Start() } catch { throw 'Cannot start ipto-network; check PATH' }
        $process.StandardInput.Close()
        $outputTask = $process.StandardOutput.ReadToEndAsync()
        $errorTask = $process.StandardError.ReadToEndAsync()
        $process.WaitForExit()
        $stdout = $outputTask.GetAwaiter().GetResult()
        $stderr = $errorTask.GetAwaiter().GetResult()
        if ($process.ExitCode -ne 0) {
            $detail = $stderr.Substring(0, [Math]::Min(1024, $stderr.Length)).Trim()
            throw "ipto-network exited with $($process.ExitCode): $detail"
        }
    } finally {
        $process.Dispose()
    }
    if ([string]::IsNullOrWhiteSpace($stdout)) { throw 'Invalid JSON from ipto-network' }
    try {
        $options = @{}
        $parameters = (Get-Command ConvertFrom-Json).Parameters
        if ($parameters.ContainsKey('NoEnumerate')) { $options.NoEnumerate = $true }
        if ($parameters.ContainsKey('DateKind')) { $options.DateKind = 'String' }
        $result = ConvertFrom-Json -InputObject $stdout -ErrorAction Stop @options
        return ,$result
    } catch {
        throw 'Invalid JSON from ipto-network'
    }
}

class IptoNetworkClient {
    [object] Me()        { return Invoke-IptoNetwork me }
    [object] Profile()   { return Invoke-IptoNetwork profile }
    [object] Listings()  { return Invoke-IptoNetwork listings }
    [object] Requests()  { return Invoke-IptoNetwork requests }
    [object] Request([object]$id) { return Invoke-IptoNetwork request @($id) }
    [object] Responses() { return Invoke-IptoNetwork responses }
    [object] Drives()    { return Invoke-IptoNetwork drives }
    [object] Offers()    { return Invoke-IptoNetwork offers }
    [object] Orders()    { return Invoke-IptoNetwork orders }
    [object] Logout()    { return Invoke-IptoNetwork logout }

    [object] Draft([object]$file) { return $this.Draft($file, $false) }
    [object] Draft([object]$file, [object]$confirm) {
        return Invoke-IptoNetwork draft @($file) $confirm
    }
    [object] Submit([object]$id, [object]$updatedAt) { return $this.Submit($id, $updatedAt, $false) }
    [object] Submit([object]$id, [object]$updatedAt, [object]$confirm) {
        return Invoke-IptoNetwork submit @($id, $updatedAt) $confirm
    }
    [object] Respond([object]$id, [object]$file) { return $this.Respond($id, $file, $false) }
    [object] Respond([object]$id, [object]$file, [object]$confirm) {
        return Invoke-IptoNetwork respond @($id, $file) $confirm
    }
}

function New-IptoNetworkClient {
    <# .SYNOPSIS
    Creates a client using the session established by ipto-network login.
    #>
    [CmdletBinding()]
    param()
    return [IptoNetworkClient]::new()
}

Export-ModuleMember -Function New-IptoNetworkClient
