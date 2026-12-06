Import-Module (Join-Path $PSScriptRoot '..\..\src\Kagong.psd1') -Force

Describe 'Kagong evaluator' {
    It 'returns FAIL for a disabled firewall' {
        $observations = @(
            New-KagongObservation -Id 'device.firewall' -Category device `
                -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
                -Value ([PSCustomObject]@{ allEnabled = $false; profileCount = 3 })
        )

        $finding = Get-KagongFindings -Observations $observations |
            Where-Object id -EQ 'firewall.enabled'

        $finding.status | Should Be 'FAIL'
    }

    It 'returns PASS for enabled firewall and recent Defender signatures' {
        $firewall = New-KagongObservation -Id 'device.firewall' -Category device `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{ allEnabled = $true; profileCount = 3 })
        $defender = New-KagongObservation -Id 'device.defender' -Category device `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                realTimeProtectionEnabled = $true
                antivirusEnabled = $true
                signatureAgeDays = 2
            })
        $observations = @($firewall, $defender)

        $findings = Get-KagongFindings -Observations $observations
        ($findings | Where-Object id -EQ 'firewall.enabled').status | Should Be 'PASS'
        ($findings | Where-Object id -EQ 'defender.realtime-and-signatures').status | Should Be 'PASS'
    }

    It 'never converts missing observations to FAIL' {
        $observations = @(
            New-KagongObservation -Id 'device.firewall' -Category device `
                -Status unavailable -Confidence verified -Source 'test' -CollectionMethod api `
                -Value $null -Error 'Unavailable'
        )

        $finding = Get-KagongFindings -Observations $observations |
            Where-Object id -EQ 'firewall.enabled'

        $finding.status | Should Be 'UNKNOWN'
    }

    It 'classifies WPA3 and open networks with documented confidence' {
        $wpa3 = New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'test' -CollectionMethod command `
            -Value ([PSCustomObject]@{ authentication = 'WPA3-Personal'; cipher = 'CCMP' })
        $open = New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'test' -CollectionMethod command `
            -Value ([PSCustomObject]@{ authentication = 'Open'; cipher = 'None' })

        ($wpa3 | ForEach-Object { Get-KagongFindings -Observations $_ } |
            Where-Object id -EQ 'wireless.authentication').status | Should Be 'PASS'
        ($open | ForEach-Object { Get-KagongFindings -Observations $_ } |
            Where-Object id -EQ 'wireless.authentication').status | Should Be 'WARN'
        (Get-KagongFindings -Observations $wpa3 |
            Where-Object id -EQ 'wireless.authentication').confidence | Should Be 'heuristic'
    }

    It 'does not infer active VPN from virtual-adapter signals alone' {
        $vpn = New-KagongObservation -Id 'network.vpn' -Category network `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod derived `
            -Value ([PSCustomObject]@{
                vpnConnectionApiAvailable = $false
                configuredConnectionCount = $null
                activeConnectionCount = 0
                adapterSignalCount = 2
                allUserScopePermissionLimited = $false
            })

        $finding = Get-KagongFindings -Observations @($vpn) |
            Where-Object id -EQ 'network.vpn-active'

        $finding.status | Should Be 'UNKNOWN'
    }

    It 'does not infer remote accessibility from local listeners' {
        $listeners = New-KagongObservation -Id 'network.listeners' -Category network `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                tcpListeningCount = 8
                udpListeningCount = 3
                wildcardTcpListenerCount = 4
                wildcardUdpListenerCount = 1
            })

        $finding = Get-KagongFindings -Observations @($listeners) |
            Where-Object id -EQ 'network.listeners-summary'

        $finding.status | Should Be 'INFO'
    }

    It 'does not infer MAC randomization from locally administered addresses' {
        $randomization = New-KagongObservation -Id 'wireless.mac-randomization' -Category wireless `
            -Status observed -Confidence heuristic -Source 'test' -CollectionMethod heuristic `
            -Value ([PSCustomObject]@{
                adapterCount = 1
                randomizationPropertySignalCount = 0
                randomizationEnabledSignalCount = 0
                randomizationDisabledSignalCount = 0
                locallyAdministeredMacCount = 1
                randomizationSupportUnknown = $true
            })

        $finding = Get-KagongFindings -Observations @($randomization) |
            Where-Object id -EQ 'wireless.mac-randomization-config'

        $finding.status | Should Be 'UNKNOWN'
    }

    It 'marks sharing configuration as WARN when RDP is allowed' {
        $sharing = New-KagongObservation -Id 'network.sharing' -Category network `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod derived `
            -Value ([PSCustomObject]@{
                fileSharingServiceRunning = $false
                remoteDesktopServiceRunning = $true
                remoteDesktopConnectionsAllowed = $true
            })

        $finding = Get-KagongFindings -Observations @($sharing) |
            Where-Object id -EQ 'network.sharing-config'

        $finding.status | Should Be 'WARN'
    }

    It 'treats private profile as contextual INFO on secured wireless' {
        $profile = New-KagongObservation -Id 'network.connection-profile' -Category network `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{ categories = @('Private') })
        $wireless = New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'test' -CollectionMethod command `
            -Value ([PSCustomObject]@{ authentication = 'WPA2-Personal'; cipher = 'CCMP' })

        $finding = Get-KagongFindings -Observations @($profile, $wireless) |
            Where-Object id -EQ 'network.profile'

        $finding.status | Should Be 'INFO'
    }

    It 'warns on private profile with open wireless context' {
        $profile = New-KagongObservation -Id 'network.connection-profile' -Category network `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{ categories = @('Private') })
        $wireless = New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'test' -CollectionMethod command `
            -Value ([PSCustomObject]@{ authentication = 'Open'; cipher = 'None' })

        $finding = Get-KagongFindings -Observations @($profile, $wireless) |
            Where-Object id -EQ 'network.profile'

        $finding.status | Should Be 'WARN'
    }

    It 'does not fail when Defender is off but another antivirus is enabled' {
        $defender = New-KagongObservation -Id 'device.defender' -Category device `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                realTimeProtectionEnabled = $false
                antivirusEnabled = $true
                signatureAgeDays = $null
            })

        $finding = Get-KagongFindings -Observations @($defender) |
            Where-Object id -EQ 'defender.realtime-and-signatures'

        $finding.status | Should Be 'INFO'
    }

    It 'treats missing Defender real-time state as UNKNOWN' {
        $defender = New-KagongObservation -Id 'device.defender' -Category device `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                realTimeProtectionEnabled = $null
                antivirusEnabled = $true
                signatureAgeDays = $null
            })

        $finding = Get-KagongFindings -Observations @($defender) |
            Where-Object id -EQ 'defender.realtime-and-signatures'

        $finding.status | Should Be 'UNKNOWN'
    }

    It 'uses UNKNOWN when DNS interface shape is unavailable' {
        $dns = New-KagongObservation -Id 'network.dns' -Category network `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                configured = $false
                serverCount = 0
                interfaceCount = 0
                interfaceCountWithDns = 0
            })

        $finding = Get-KagongFindings -Observations @($dns) |
            Where-Object id -EQ 'network.dns-configured'

        $finding.status | Should Be 'UNKNOWN'
    }

    It 'uses INFO for file-sharing service context without RDP exposure evidence' {
        $sharing = New-KagongObservation -Id 'network.sharing' -Category network `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod derived `
            -Value ([PSCustomObject]@{
                fileSharingServiceRunning = $true
                remoteDesktopServiceRunning = $false
                remoteDesktopConnectionsAllowed = $false
            })

        $finding = Get-KagongFindings -Observations @($sharing) |
            Where-Object id -EQ 'network.sharing-config'

        $finding.status | Should Be 'INFO'
    }

    It 'records heuristic context for open wireless findings' {
        $open = New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'test' -CollectionMethod command `
            -Value ([PSCustomObject]@{ authentication = 'Open'; cipher = 'None' })

        $finding = Get-KagongFindings -Observations @($open) |
            Where-Object id -EQ 'wireless.authentication'

        $finding.evaluation.conclusion | Should Be 'heuristic'
        $finding.evaluation.context | Should Match 'Open Wi-Fi does not imply HTTPS'
    }

    It 'uses INFO for configured DNS without claiming encrypted DNS' {
        $dns = New-KagongObservation -Id 'network.dns' -Category network `
            -Status observed -Confidence verified -Source 'test' -CollectionMethod api `
            -Value ([PSCustomObject]@{ configured = $true; serverCount = 2 })

        $finding = Get-KagongFindings -Observations @($dns) |
            Where-Object id -EQ 'network.dns-configured'

        $finding.status | Should Be 'INFO'
        $finding.evaluation.context | Should Match 'not proof of DNS-over-HTTPS'
    }

    It 'maps unsupported observations to UNKNOWN findings' {
        $dns = New-KagongObservation -Id 'network.dns' -Category network `
            -Status unsupported -Confidence verified -Source 'test' -CollectionMethod api `
            -Value $null -Error 'Capability not present' -ErrorCode 'unsupported.capability'

        $finding = Get-KagongFindings -Observations @($dns) |
            Where-Object id -EQ 'network.dns-configured'

        $finding.status | Should Be 'UNKNOWN'
        $finding.observationStatus | Should Be 'unsupported'
    }
}
