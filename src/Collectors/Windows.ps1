Set-StrictMode -Version 2.0

function Get-SSIDiousNetshWirelessObservation {
    [CmdletBinding()]
    param()

    $netsh = Get-Command netsh.exe -ErrorAction SilentlyContinue
    if (-not $netsh) {
        return New-SSIDiousObservation -Id 'wireless.active-profile' -Category wireless `
            -Status unavailable -Confidence heuristic -Source 'netsh wlan' -CollectionMethod command `
            -Value $null -Error 'netsh.exe is unavailable' -ErrorCode 'command.missing'
    }

    try {
        $text = & $netsh.Source wlan show interfaces 2>&1
        $lines = @($text | Out-String -Width 4096).Trim().Split([Environment]::NewLine)
        $values = @{}

        foreach ($line in $lines) {
            $colon = $line.IndexOf(':')
            if ($colon -lt 1) {
                continue
            }

            $key = $line.Substring(0, $colon).Trim().ToLowerInvariant()
            $value = $line.Substring($colon + 1).Trim()
            if ($key -match 'authentication') {
                $values.authentication = $value
            }
            elseif ($key -match 'cipher') {
                $values.cipher = $value
            }
            elseif ($key -match '(^| )state($| )') {
                $values.state = $value
            }
            elseif ($key -match 'radio type') {
                $values.radioType = $value
            }
        }

        if (-not $values.ContainsKey('authentication') -and -not $values.ContainsKey('cipher')) {
            return New-SSIDiousObservation -Id 'wireless.active-profile' -Category wireless `
                -Status unknown -Confidence heuristic -Source 'netsh wlan' -CollectionMethod heuristic `
                -Value $null -Error 'The active wireless profile could not be parsed' -ErrorCode 'parse.unknown'
        }

        $auth = if ($values.ContainsKey('authentication')) { $values.authentication } else { $null }
        $cipher = if ($values.ContainsKey('cipher')) { $values.cipher } else { $null }

        return New-SSIDiousObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'netsh wlan' -CollectionMethod command `
            -Value ([PSCustomObject]@{
                state = if ($values.ContainsKey('state')) { $values.state } else { $null }
                authentication = $auth
                cipher = $cipher
                radioType = if ($values.ContainsKey('radioType')) { $values.radioType } else { $null }
            })
    }
    catch {
        $failure = Get-SSIDiousCollectionFailure -Exception $_.Exception
        return New-SSIDiousObservation -Id 'wireless.active-profile' -Category wireless `
            -Status $failure.status -Confidence heuristic -Source 'netsh wlan' -CollectionMethod command `
            -Value $null -Error $failure.message -ErrorCode $failure.code
    }
}

function Get-SSIDiousWindowsObservations {
    [CmdletBinding()]
    param()

    $observations = @()

    $firewallCmd = Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue
    if ($firewallCmd) {
        try {
            $profiles = @(Get-NetFirewallProfile -ErrorAction Stop)
            $allEnabled = $profiles.Count -gt 0 -and @($profiles | Where-Object { -not $_.Enabled }).Count -eq 0
            $observations += New-SSIDiousObservation -Id 'device.firewall' -Category device `
                -Status observed -Confidence verified -Source 'Get-NetFirewallProfile' -CollectionMethod api `
                -Value ([PSCustomObject]@{
                    profileCount = $profiles.Count
                    allEnabled = [bool]$allEnabled
                })
        }
        catch {
            $failure = Get-SSIDiousCollectionFailure -Exception $_.Exception
            $observations += New-SSIDiousObservation -Id 'device.firewall' -Category device `
                -Status $failure.status -Confidence verified -Source 'Get-NetFirewallProfile' -CollectionMethod api `
                -Value $null -Error $failure.message -ErrorCode $failure.code
        }
    }
    else {
        $observations += New-SSIDiousObservation -Id 'device.firewall' -Category device `
            -Status unsupported -Confidence verified -Source 'Get-NetFirewallProfile' -CollectionMethod api `
            -Value $null -Error 'Get-NetFirewallProfile is unavailable' -ErrorCode 'api.unsupported'
    }

    $profileCmd = Get-Command Get-NetConnectionProfile -ErrorAction SilentlyContinue
    if ($profileCmd) {
        try {
            $profiles = @(Get-NetConnectionProfile -ErrorAction Stop)
            $categories = @($profiles | ForEach-Object { $_.NetworkCategory.ToString() } | Select-Object -Unique)
            $ipv4 = @($profiles | Where-Object { $_.IPv4Connectivity -ne 'Disconnected' }).Count -gt 0
            $ipv6 = @($profiles | Where-Object { $_.IPv6Connectivity -ne 'Disconnected' }).Count -gt 0
            $observations += New-SSIDiousObservation -Id 'network.connection-profile' -Category network `
                -Status observed -Confidence verified -Source 'Get-NetConnectionProfile' -CollectionMethod api `
                -Value ([PSCustomObject]@{
                    categories = @($categories)
                    hasIpv4Connectivity = [bool]$ipv4
                    hasIpv6Connectivity = [bool]$ipv6
                })
        }
        catch {
            $failure = Get-SSIDiousCollectionFailure -Exception $_.Exception
            $observations += New-SSIDiousObservation -Id 'network.connection-profile' -Category network `
                -Status $failure.status -Confidence verified -Source 'Get-NetConnectionProfile' -CollectionMethod api `
                -Value $null -Error $failure.message -ErrorCode $failure.code
        }
    }
    else {
        $observations += New-SSIDiousObservation -Id 'network.connection-profile' -Category network `
            -Status unsupported -Confidence verified -Source 'Get-NetConnectionProfile' -CollectionMethod api `
            -Value $null -Error 'Get-NetConnectionProfile is unavailable' -ErrorCode 'api.unsupported'
    }

    $dnsCmd = Get-Command Get-DnsClientServerAddress -ErrorAction SilentlyContinue
    if ($dnsCmd) {
        try {
            $dns = @(Get-DnsClientServerAddress -ErrorAction Stop)
            $serverCount = @($dns | ForEach-Object { $_.ServerAddresses } | Where-Object { $_ }).Count
            $observations += New-SSIDiousObservation -Id 'network.dns' -Category network `
                -Status observed -Confidence verified -Source 'Get-DnsClientServerAddress' -CollectionMethod api `
                -Value ([PSCustomObject]@{
                    configured = [bool]($serverCount -gt 0)
                    serverCount = $serverCount
                })
        }
        catch {
            $failure = Get-SSIDiousCollectionFailure -Exception $_.Exception
            $observations += New-SSIDiousObservation -Id 'network.dns' -Category network `
                -Status $failure.status -Confidence verified -Source 'Get-DnsClientServerAddress' -CollectionMethod api `
                -Value $null -Error $failure.message -ErrorCode $failure.code
        }
    }
    else {
        $observations += New-SSIDiousObservation -Id 'network.dns' -Category network `
            -Status unsupported -Confidence verified -Source 'Get-DnsClientServerAddress' -CollectionMethod api `
            -Value $null -Error 'Get-DnsClientServerAddress is unavailable' -ErrorCode 'api.unsupported'
    }

    $mpCmd = Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue
    if ($mpCmd) {
        try {
            $status = Get-MpComputerStatus -ErrorAction Stop
            $signatureAge = $null
            if ($null -ne $status.AntivirusSignatureAge) {
                $signatureAge = [int]$status.AntivirusSignatureAge
            }

            $observations += New-SSIDiousObservation -Id 'device.defender' -Category device `
                -Status observed -Confidence verified -Source 'Get-MpComputerStatus' -CollectionMethod api `
                -Value ([PSCustomObject]@{
                    realTimeProtectionEnabled = [bool]$status.RealTimeProtectionEnabled
                    antivirusEnabled = [bool]$status.AntivirusEnabled
                    signatureAgeDays = $signatureAge
                })
        }
        catch {
            $failure = Get-SSIDiousCollectionFailure -Exception $_.Exception
            $observations += New-SSIDiousObservation -Id 'device.defender' -Category device `
                -Status $failure.status -Confidence verified -Source 'Get-MpComputerStatus' -CollectionMethod api `
                -Value $null -Error $failure.message -ErrorCode $failure.code
        }
    }
    else {
        $observations += New-SSIDiousObservation -Id 'device.defender' -Category device `
            -Status unsupported -Confidence verified -Source 'Get-MpComputerStatus' -CollectionMethod api `
            -Value $null -Error 'Get-MpComputerStatus is unavailable' -ErrorCode 'api.unsupported'
    }

    $observations += Get-SSIDiousNetshWirelessObservation
    return $observations
}
