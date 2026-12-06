@{
    RootModule = 'Kagong.psm1'
    ModuleVersion = '0.1.0'
    GUID = '6af2cda7-7a58-4e4e-bbec-1f2ea65075a2'
    Author = 'Kagong'
    Description = 'Privacy-first Windows network security auditor'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'Invoke-KagongAudit',
        'New-KagongObservation',
        'Get-KagongWindowsObservations',
        'Get-KagongFindings',
        'Write-KagongTerminal',
        'Write-KagongJson',
        'Write-KagongHtml'
    )
    PrivateData = @{
        PSData = @{
            Tags = @('security', 'network', 'windows', 'privacy')
        }
    }
}
