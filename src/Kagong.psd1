@{
    RootModule = 'SSIDious.psm1'
    ModuleVersion = '0.1.0'
    GUID = '6af2cda7-7a58-4e4e-bbec-1f2ea65075a2'
    Author = 'SSIDious'
    Description = 'Privacy-first Windows network security auditor'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'Invoke-SSIDiousAudit',
        'New-SSIDiousObservation',
        'Get-SSIDiousWindowsObservations',
        'Get-SSIDiousFindings',
        'Write-SSIDiousTerminal',
        'Write-SSIDiousJson',
        'Write-SSIDiousHtml'
    )
    PrivateData = @{
        PSData = @{
            Tags = @('security', 'network', 'windows', 'privacy')
        }
    }
}
