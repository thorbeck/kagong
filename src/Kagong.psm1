$script:ModuleRoot = $PSScriptRoot

. (Join-Path $PSScriptRoot 'Contract.ps1')
. (Join-Path $PSScriptRoot 'Collectors/Windows.ps1')
. (Join-Path $PSScriptRoot 'Evaluate.ps1')
. (Join-Path $PSScriptRoot 'Presenters.ps1')

function Invoke-KagongAudit {
    [CmdletBinding()]
    param()

    $observations = @(Get-KagongWindowsObservations)
    $findings = @(Get-KagongFindings -Observations $observations)
    $unavailable = @($observations | Where-Object { $_.status -ne 'observed' })
    $collectionStatus = if ($unavailable.Count -eq 0) { 'complete' } else { 'partial' }
    $limitations = @()
    $errors = @()
    foreach ($observation in $unavailable) {
        $message = if ($observation.error) { $observation.error } else { 'Collection capability is limited.' }
        $issue = New-KagongCollectionIssue `
            -ObservationId $observation.id `
            -Kind $observation.status `
            -Message $message `
            -Source $observation.source `
            -Code $observation.errorCode
        if ($observation.status -in @('unsupported', 'permissionDenied')) {
            $limitations += $issue
        }
        else {
            $errors += $issue
        }
    }

    [PSCustomObject]@{
        schemaVersion = '1.2'
        generatedAt = [DateTime]::UtcNow.ToString('o')
        application = [PSCustomObject]@{
            name = 'Kagong'
            version = '0.1.0'
        }
        platform = [PSCustomObject]@{
            name = 'Windows'
            family = 'windows'
            version = [Environment]::OSVersion.Version.ToString()
            powershell = $PSVersionTable.PSVersion.ToString()
        }
        collector = [PSCustomObject]@{
            name = 'windows-powershell-collector'
            version = '1.2'
            isElevated = ([bool](([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] 'Administrator')))
        }
        collectionStatus = $collectionStatus
        collection = [PSCustomObject]@{
            status = $collectionStatus
            limitations = $limitations
            errors = $errors
        }
        privacy = [PSCustomObject]@{
            profile = 'default-redacted'
            redactedFields = @('ssid', 'bssid', 'macAddress', 'hostname', 'ipAddress')
            containsSensitiveIdentifiers = $false
        }
        observations = $observations
        findings = $findings
    }
}

Export-ModuleMember -Function @(
    'Invoke-KagongAudit',
    'New-KagongObservation',
    'Get-KagongWindowsObservations',
    'Get-KagongFindings',
    'Write-KagongTerminal',
    'Write-KagongJson',
    'Write-KagongHtml'
)
