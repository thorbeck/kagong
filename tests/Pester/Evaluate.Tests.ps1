Import-Module (Join-Path $PSScriptRoot '..\..\src\SSIDious.psd1') -Force

Describe 'SSIDious evaluator' {
    It 'returns FAIL for a disabled firewall' {
        $observations = @(
            New-SSIDiousObservation -Id 'device.firewall' -Category device `
                -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
                -Value ([PSCustomObject]@{ allEnabled = $false; profileCount = 3 })
        )

        $finding = Get-SSIDiousFindings -Observations $observations |
            Where-Object id -EQ 'firewall.enabled'

        $finding.status | Should Be 'FAIL'
    }

    It 'returns PASS for enabled firewall and recent Defender signatures' {
        $firewall = New-SSIDiousObservation -Id 'device.firewall' -Category device `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{ allEnabled = $true; profileCount = 3 })
        $defender = New-SSIDiousObservation -Id 'device.defender' -Category device `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                realTimeProtectionEnabled = $true
                antivirusEnabled = $true
                signatureAgeDays = 2
            })
        $observations = @($firewall, $defender)

        $findings = Get-SSIDiousFindings -Observations $observations
        ($findings | Where-Object id -EQ 'firewall.enabled').status | Should Be 'PASS'
        ($findings | Where-Object id -EQ 'defender.realtime-and-signatures').status | Should Be 'PASS'
    }

    It 'never converts missing observations to FAIL' {
        $observations = @(
            New-SSIDiousObservation -Id 'device.firewall' -Category device `
                -Status unavailable -Confidence verified -Source 'test' -CollectionMethod api `
                -Value $null -Error 'Unavailable'
        )

        $finding = Get-SSIDiousFindings -Observations $observations |
            Where-Object id -EQ 'firewall.enabled'

        $finding.status | Should Be 'UNKNOWN'
    }

    It 'classifies WPA3 and open networks with documented confidence' {
        $wpa3 = New-SSIDiousObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'test' -CollectionMethod command `
            -Value ([PSCustomObject]@{ authentication = 'WPA3-Personal'; cipher = 'CCMP' })
        $open = New-SSIDiousObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'test' -CollectionMethod command `
            -Value ([PSCustomObject]@{ authentication = 'Open'; cipher = 'None' })

        ($wpa3 | ForEach-Object { Get-SSIDiousFindings -Observations $_ } |
            Where-Object id -EQ 'wireless.authentication').status | Should Be 'PASS'
        ($open | ForEach-Object { Get-SSIDiousFindings -Observations $_ } |
            Where-Object id -EQ 'wireless.authentication').status | Should Be 'WARN'
        (Get-SSIDiousFindings -Observations $wpa3 |
            Where-Object id -EQ 'wireless.authentication').confidence | Should Be 'heuristic'
    }
}
