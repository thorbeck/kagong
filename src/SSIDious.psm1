$script:ModuleRoot = $PSScriptRoot

. (Join-Path $PSScriptRoot 'Contract.ps1')
. (Join-Path $PSScriptRoot 'Collectors/Windows.ps1')
. (Join-Path $PSScriptRoot 'Evaluate.ps1')
. (Join-Path $PSScriptRoot 'Presenters.ps1')

function Invoke-SSIDiousAudit {
    [CmdletBinding()]
    param()

    $observations = @(Get-SSIDiousWindowsObservations)
    $findings = @(Get-SSIDiousFindings -Observations $observations)
    $unavailable = @($observations | Where-Object { $_.status -ne 'observed' })
    $collectionStatus = if ($unavailable.Count -eq 0) { 'complete' } else { 'partial' }

    [PSCustomObject]@{
        schemaVersion = '1.0'
        generatedAt = [DateTime]::UtcNow.ToString('o')
        application = [PSCustomObject]@{
            name = 'SSIDious'
            version = '0.1.0'
        }
        platform = [PSCustomObject]@{
            name = 'Windows'
            version = [Environment]::OSVersion.Version.ToString()
            powershell = $PSVersionTable.PSVersion.ToString()
        }
        collectionStatus = $collectionStatus
        observations = $observations
        findings = $findings
    }
}

Export-ModuleMember -Function @(
    'Invoke-SSIDiousAudit',
    'New-SSIDiousObservation',
    'Get-SSIDiousWindowsObservations',
    'Get-SSIDiousFindings',
    'Write-SSIDiousTerminal',
    'Write-SSIDiousJson',
    'Write-SSIDiousHtml'
)
