Set-StrictMode -Version 2.0

function Get-KagongNetshWirelessObservation {
    [CmdletBinding()]
    param()

    $netsh = Get-Command netsh.exe -ErrorAction SilentlyContinue
    if (-not $netsh) {
        return New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
            -Status unavailable -Confidence heuristic -Source 'netsh wlan' -CollectionMethod command `
            -Value $null -Error 'netsh.exe is unavailable' -ErrorCode 'command.missing' `
            -RedactedFields @('ssid', 'bssid', 'macAddress')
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

        if ($values.ContainsKey('state') -and [string]::Equals([string]$values.state, 'disconnected', [System.StringComparison]::OrdinalIgnoreCase)) {
            return New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
                -Status observed -Confidence heuristic -Source 'netsh wlan' -CollectionMethod command `
                -Value ([PSCustomObject]@{
                    connected = $false
                    authentication = $null
                    cipher = $null
                    radioType = if ($values.ContainsKey('radioType')) { $values.radioType } else { $null }
                }) -RedactedFields @('ssid', 'bssid', 'macAddress')
        }

        if (-not $values.ContainsKey('authentication') -and -not $values.ContainsKey('cipher')) {
            return New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
                -Status unknown -Confidence heuristic -Source 'netsh wlan' -CollectionMethod heuristic `
                -Value $null -Error 'The active wireless profile could not be parsed from localized output' -ErrorCode 'parse.unknown' `
                -RedactedFields @('ssid', 'bssid', 'macAddress')
        }

        return New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
            -Status observed -Confidence heuristic -Source 'netsh wlan' -CollectionMethod command `
            -Value ([PSCustomObject]@{
                connected = $true
                authentication = if ($values.ContainsKey('authentication')) { $values.authentication } else { $null }
                cipher = if ($values.ContainsKey('cipher')) { $values.cipher } else { $null }
                radioType = if ($values.ContainsKey('radioType')) { $values.radioType } else { $null }
            }) -RedactedFields @('ssid', 'bssid', 'macAddress')
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'wireless.active-profile' -Category wireless `
            -Status $failure.status -Confidence heuristic -Source 'netsh wlan' -CollectionMethod command `
            -Value $null -Error $failure.message -ErrorCode $failure.code `
            -RedactedFields @('ssid', 'bssid', 'macAddress')
    }
}

function Get-KagongWirelessConnectionObservation {
    [CmdletBinding()]
    param()

    $adapterCmd = Get-Command Get-NetAdapter -ErrorAction SilentlyContinue
    if (-not $adapterCmd) {
        return New-KagongObservation -Id 'wireless.connection' -Category wireless `
            -Status unsupported -Confidence verified -Source 'Get-NetAdapter' -CollectionMethod api `
            -Value $null -Error 'Get-NetAdapter is unavailable' -ErrorCode 'api.unsupported'
    }

    try {
        $adapters = @(Get-NetAdapter -ErrorAction Stop)
        $wifiAdapters = @(
            $adapters | Where-Object {
                $_.NdisPhysicalMedium -eq 'Native 802.11' -or
                $_.Name -match 'wi-?fi|wlan|wireless' -or
                $_.InterfaceDescription -match 'wi-?fi|wlan|wireless'
            }
        )
        $active = @($wifiAdapters | Where-Object { $_.Status -eq 'Up' })
        $maxRx = @($active | ForEach-Object { [double]$_.ReceiveLinkSpeed }) | Sort-Object -Descending | Select-Object -First 1
        $maxTx = @($active | ForEach-Object { [double]$_.TransmitLinkSpeed }) | Sort-Object -Descending | Select-Object -First 1
        $maxRxMbps = if ($maxRx) { [Math]::Round(($maxRx / 1000000.0), 2) } else { $null }
        $maxTxMbps = if ($maxTx) { [Math]::Round(($maxTx / 1000000.0), 2) } else { $null }

        return New-KagongObservation -Id 'wireless.connection' -Category wireless `
            -Status observed -Confidence verified -Source 'Get-NetAdapter' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                adapterCount = $wifiAdapters.Count
                activeAdapterCount = $active.Count
                hasWirelessAdapter = [bool]($wifiAdapters.Count -gt 0)
                hasActiveWirelessConnection = [bool]($active.Count -gt 0)
                maxReceiveLinkMbps = $maxRxMbps
                maxTransmitLinkMbps = $maxTxMbps
            })
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'wireless.connection' -Category wireless `
            -Status $failure.status -Confidence verified -Source 'Get-NetAdapter' -CollectionMethod api `
            -Value $null -Error $failure.message -ErrorCode $failure.code
    }
}

function Get-KagongMacRandomizationObservation {
    [CmdletBinding()]
    param()

    $adapterCmd = Get-Command Get-NetAdapter -ErrorAction SilentlyContinue
    $advancedCmd = Get-Command Get-NetAdapterAdvancedProperty -ErrorAction SilentlyContinue
    if (-not $adapterCmd) {
        return New-KagongObservation -Id 'wireless.mac-randomization' -Category wireless `
            -Status unsupported -Confidence heuristic -Source 'Get-NetAdapter' -CollectionMethod api `
            -Value $null -Error 'Get-NetAdapter is unavailable' -ErrorCode 'api.unsupported' `
            -RedactedFields @('macAddress')
    }

    try {
        $adapters = @(Get-NetAdapter -ErrorAction Stop)
        $wifiAdapters = @(
            $adapters | Where-Object {
                $_.NdisPhysicalMedium -eq 'Native 802.11' -or
                $_.Name -match 'wi-?fi|wlan|wireless' -or
                $_.InterfaceDescription -match 'wi-?fi|wlan|wireless'
            }
        )

        $locallyAdministeredCount = 0
        foreach ($adapter in $wifiAdapters) {
            $mac = [string]$adapter.MacAddress
            if (-not $mac) {
                continue
            }

            $hex = ($mac -replace '[-:]', '')
            if ($hex.Length -lt 2) {
                continue
            }

            try {
                $firstByte = [Convert]::ToInt32($hex.Substring(0, 2), 16)
                if (($firstByte -band 2) -eq 2) {
                    $locallyAdministeredCount++
                }
            }
            catch {
            }
        }

        $signals = @()
        if ($advancedCmd) {
            foreach ($adapter in $wifiAdapters) {
                try {
                    $props = @(Get-NetAdapterAdvancedProperty -Name $adapter.Name -AllProperties -ErrorAction Stop)
                    foreach ($prop in $props) {
                        $displayName = [string]$prop.DisplayName
                        $keyword = [string]$prop.RegistryKeyword
                        if ($displayName -match 'random|hardware address|locally administered' -or $keyword -match 'random|networkaddress') {
                            $signals += $prop
                        }
                    }
                }
                catch {
                }
            }
        }

        $enabledSignals = @(
            $signals | Where-Object {
                ([string]$_.DisplayValue) -match 'enable|enabled|on|yes|random' -or
                ([string]$_.RegistryValue) -eq '1'
            }
        ).Count
        $disabledSignals = @(
            $signals | Where-Object {
                ([string]$_.DisplayValue) -match 'disable|disabled|off|no' -or
                ([string]$_.RegistryValue) -eq '0'
            }
        ).Count

        return New-KagongObservation -Id 'wireless.mac-randomization' -Category wireless `
            -Status observed -Confidence heuristic -Source 'Get-NetAdapter;Get-NetAdapterAdvancedProperty' -CollectionMethod heuristic `
            -Value ([PSCustomObject]@{
                adapterCount = $wifiAdapters.Count
                randomizationPropertySignalCount = $signals.Count
                randomizationEnabledSignalCount = $enabledSignals
                randomizationDisabledSignalCount = $disabledSignals
                locallyAdministeredMacCount = $locallyAdministeredCount
                randomizationSupportUnknown = [bool]($signals.Count -eq 0)
            }) -RedactedFields @('macAddress')
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'wireless.mac-randomization' -Category wireless `
            -Status $failure.status -Confidence heuristic -Source 'Get-NetAdapter;Get-NetAdapterAdvancedProperty' -CollectionMethod heuristic `
            -Value $null -Error $failure.message -ErrorCode $failure.code `
            -RedactedFields @('macAddress')
    }
}

function Get-KagongFirewallObservation {
    [CmdletBinding()]
    param()

    $firewallCmd = Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue
    if (-not $firewallCmd) {
        return New-KagongObservation -Id 'device.firewall' -Category device `
            -Status unsupported -Confidence verified -Source 'Get-NetFirewallProfile' -CollectionMethod api `
            -Value $null -Error 'Get-NetFirewallProfile is unavailable' -ErrorCode 'api.unsupported'
    }

    try {
        $profiles = @(Get-NetFirewallProfile -ErrorAction Stop)
        $allEnabled = $profiles.Count -gt 0 -and @($profiles | Where-Object { -not $_.Enabled }).Count -eq 0
        $profilePolicies = @(
            $profiles | ForEach-Object {
                [PSCustomObject]@{
                    name = [string]$_.Name
                    enabled = [bool]$_.Enabled
                    defaultInboundAction = [string]$_.DefaultInboundAction
                    defaultOutboundAction = [string]$_.DefaultOutboundAction
                }
            }
        )

        return New-KagongObservation -Id 'device.firewall' -Category device `
            -Status observed -Confidence verified -Source 'Get-NetFirewallProfile' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                profileCount = $profiles.Count
                allEnabled = [bool]$allEnabled
                profiles = $profilePolicies
            })
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'device.firewall' -Category device `
            -Status $failure.status -Confidence verified -Source 'Get-NetFirewallProfile' -CollectionMethod api `
            -Value $null -Error $failure.message -ErrorCode $failure.code
    }
}

function Get-KagongNetworkProfileObservation {
    [CmdletBinding()]
    param()

    $profileCmd = Get-Command Get-NetConnectionProfile -ErrorAction SilentlyContinue
    if (-not $profileCmd) {
        return New-KagongObservation -Id 'network.connection-profile' -Category network `
            -Status unsupported -Confidence verified -Source 'Get-NetConnectionProfile' -CollectionMethod api `
            -Value $null -Error 'Get-NetConnectionProfile is unavailable' -ErrorCode 'api.unsupported'
    }

    try {
        $profiles = @(Get-NetConnectionProfile -ErrorAction Stop)
        $categories = @($profiles | ForEach-Object { $_.NetworkCategory.ToString() } | Select-Object -Unique)
        $ipv4 = @($profiles | Where-Object { $_.IPv4Connectivity -ne 'Disconnected' }).Count -gt 0
        $ipv6 = @($profiles | Where-Object { $_.IPv6Connectivity -ne 'Disconnected' }).Count -gt 0

        return New-KagongObservation -Id 'network.connection-profile' -Category network `
            -Status observed -Confidence verified -Source 'Get-NetConnectionProfile' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                profileCount = $profiles.Count
                categories = @($categories)
                hasIpv4Connectivity = [bool]$ipv4
                hasIpv6Connectivity = [bool]$ipv6
            })
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'network.connection-profile' -Category network `
            -Status $failure.status -Confidence verified -Source 'Get-NetConnectionProfile' -CollectionMethod api `
            -Value $null -Error $failure.message -ErrorCode $failure.code
    }
}

function Get-KagongDnsObservation {
    [CmdletBinding()]
    param()

    $dnsCmd = Get-Command Get-DnsClientServerAddress -ErrorAction SilentlyContinue
    if (-not $dnsCmd) {
        return New-KagongObservation -Id 'network.dns' -Category network `
            -Status unsupported -Confidence verified -Source 'Get-DnsClientServerAddress' -CollectionMethod api `
            -Value $null -Error 'Get-DnsClientServerAddress is unavailable' -ErrorCode 'api.unsupported'
    }

    try {
        $dns = @(Get-DnsClientServerAddress -ErrorAction Stop)
        $serversByInterface = @(
            $dns | ForEach-Object {
                $addresses = @($_.ServerAddresses | Where-Object { $_ })
                [PSCustomObject]@{
                    interfaceIndex = [int]$_.InterfaceIndex
                    serverCount = $addresses.Count
                }
            }
        )
        $serverCount = @($serversByInterface | Measure-Object -Property serverCount -Sum).Sum
        if ($null -eq $serverCount) {
            $serverCount = 0
        }
        $withDns = @($serversByInterface | Where-Object { $_.serverCount -gt 0 }).Count

        return New-KagongObservation -Id 'network.dns' -Category network `
            -Status observed -Confidence verified -Source 'Get-DnsClientServerAddress' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                configured = [bool]($serverCount -gt 0)
                serverCount = [int]$serverCount
                interfaceCount = $serversByInterface.Count
                interfaceCountWithDns = $withDns
            }) -RedactedFields @('ipAddress')
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'network.dns' -Category network `
            -Status $failure.status -Confidence verified -Source 'Get-DnsClientServerAddress' -CollectionMethod api `
            -Value $null -Error $failure.message -ErrorCode $failure.code `
            -RedactedFields @('ipAddress')
    }
}

function Get-KagongDefenderObservation {
    [CmdletBinding()]
    param()

    $mpCmd = Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue
    if (-not $mpCmd) {
        return New-KagongObservation -Id 'device.defender' -Category device `
            -Status unsupported -Confidence verified -Source 'Get-MpComputerStatus' -CollectionMethod api `
            -Value $null -Error 'Get-MpComputerStatus is unavailable' -ErrorCode 'api.unsupported'
    }

    try {
        $status = Get-MpComputerStatus -ErrorAction Stop
        $signatureAge = $null
        $properties = $status.PSObject.Properties.Name
        if (($properties -contains 'AntivirusSignatureAge') -and $null -ne $status.AntivirusSignatureAge) {
            $signatureAge = [int]$status.AntivirusSignatureAge
        }
        $realTimeProtection = $null
        if (($properties -contains 'RealTimeProtectionEnabled') -and $null -ne $status.RealTimeProtectionEnabled) {
            $realTimeProtection = [bool]$status.RealTimeProtectionEnabled
        }
        $antivirusEnabled = $null
        if (($properties -contains 'AntivirusEnabled') -and $null -ne $status.AntivirusEnabled) {
            $antivirusEnabled = [bool]$status.AntivirusEnabled
        }
        $antiSpywareEnabled = $null
        if (($properties -contains 'AntispywareEnabled') -and $null -ne $status.AntispywareEnabled) {
            $antiSpywareEnabled = [bool]$status.AntispywareEnabled
        }
        $tamperProtected = $null
        if (($properties -contains 'IsTamperProtected') -and $null -ne $status.IsTamperProtected) {
            $tamperProtected = [bool]$status.IsTamperProtected
        }

        return New-KagongObservation -Id 'device.defender' -Category device `
            -Status observed -Confidence verified -Source 'Get-MpComputerStatus' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                realTimeProtectionEnabled = $realTimeProtection
                antivirusEnabled = $antivirusEnabled
                antiSpywareEnabled = $antiSpywareEnabled
                signatureAgeDays = $signatureAge
                isTamperProtected = $tamperProtected
            })
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'device.defender' -Category device `
            -Status $failure.status -Confidence verified -Source 'Get-MpComputerStatus' -CollectionMethod api `
            -Value $null -Error $failure.message -ErrorCode $failure.code
    }
}

function Get-KagongNetworkInterfacesObservation {
    [CmdletBinding()]
    param()

    $adapterCmd = Get-Command Get-NetAdapter -ErrorAction SilentlyContinue
    if (-not $adapterCmd) {
        return New-KagongObservation -Id 'network.interfaces' -Category network `
            -Status unsupported -Confidence verified -Source 'Get-NetAdapter' -CollectionMethod api `
            -Value $null -Error 'Get-NetAdapter is unavailable' -ErrorCode 'api.unsupported'
    }

    try {
        $adapters = @(Get-NetAdapter -ErrorAction Stop)
        $up = @($adapters | Where-Object { $_.Status -eq 'Up' })
        $physical = @($adapters | Where-Object { $_.HardwareInterface -eq $true })
        $wireless = @(
            $adapters | Where-Object {
                $_.NdisPhysicalMedium -eq 'Native 802.11' -or
                $_.Name -match 'wi-?fi|wlan|wireless' -or
                $_.InterfaceDescription -match 'wi-?fi|wlan|wireless'
            }
        )

        return New-KagongObservation -Id 'network.interfaces' -Category network `
            -Status observed -Confidence verified -Source 'Get-NetAdapter' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                totalInterfaceCount = $adapters.Count
                upInterfaceCount = $up.Count
                physicalInterfaceCount = $physical.Count
                wirelessInterfaceCount = $wireless.Count
                virtualInterfaceCount = [Math]::Max($adapters.Count - $physical.Count, 0)
            })
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'network.interfaces' -Category network `
            -Status $failure.status -Confidence verified -Source 'Get-NetAdapter' -CollectionMethod api `
            -Value $null -Error $failure.message -ErrorCode $failure.code
    }
}

function Get-KagongRoutingObservation {
    [CmdletBinding()]
    param()

    $routeCmd = Get-Command Get-NetRoute -ErrorAction SilentlyContinue
    if (-not $routeCmd) {
        return New-KagongObservation -Id 'network.routing' -Category network `
            -Status unsupported -Confidence verified -Source 'Get-NetRoute' -CollectionMethod api `
            -Value $null -Error 'Get-NetRoute is unavailable' -ErrorCode 'api.unsupported'
    }

    try {
        $routes = @(Get-NetRoute -ErrorAction Stop)
        $defaults = @(
            $routes | Where-Object {
                $_.DestinationPrefix -in @('0.0.0.0/0', '::/0') -and $_.State -eq 'Alive'
            }
        )
        $defaultV4 = @($defaults | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' })
        $defaultV6 = @($defaults | Where-Object { $_.DestinationPrefix -eq '::/0' })
        $interfaces = @($defaults | ForEach-Object { $_.InterfaceIndex } | Select-Object -Unique)

        return New-KagongObservation -Id 'network.routing' -Category network `
            -Status observed -Confidence verified -Source 'Get-NetRoute' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                hasDefaultRoute = [bool]($defaults.Count -gt 0)
                defaultRouteCount = $defaults.Count
                ipv4DefaultRouteCount = $defaultV4.Count
                ipv6DefaultRouteCount = $defaultV6.Count
                defaultRouteInterfaceCount = $interfaces.Count
            }) -RedactedFields @('ipAddress')
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'network.routing' -Category network `
            -Status $failure.status -Confidence verified -Source 'Get-NetRoute' -CollectionMethod api `
            -Value $null -Error $failure.message -ErrorCode $failure.code `
            -RedactedFields @('ipAddress')
    }
}

function Get-KagongVpnObservation {
    [CmdletBinding()]
    param()

    $vpnCmd = Get-Command Get-VpnConnection -ErrorAction SilentlyContinue
    $adapterCmd = Get-Command Get-NetAdapter -ErrorAction SilentlyContinue
    if (-not $vpnCmd -and -not $adapterCmd) {
        return New-KagongObservation -Id 'network.vpn' -Category network `
            -Status unsupported -Confidence verified -Source 'Get-VpnConnection;Get-NetAdapter' -CollectionMethod derived `
            -Value $null -Error 'VPN-related APIs are unavailable' -ErrorCode 'api.unsupported'
    }

    $configured = $null
    $active = $null
    $allUserPermissionLimited = $false
    $adapterSignals = $null

    if ($vpnCmd) {
        try {
            $userConnections = @(Get-VpnConnection -ErrorAction Stop)
            $configured = $userConnections.Count
            $active = @($userConnections | Where-Object { $_.ConnectionStatus -eq 'Connected' }).Count

            try {
                $allUserConnections = @(Get-VpnConnection -AllUserConnection -ErrorAction Stop)
                if ($allUserConnections.Count -gt $configured) {
                    $configured = $allUserConnections.Count
                    $active = @($allUserConnections | Where-Object { $_.ConnectionStatus -eq 'Connected' }).Count
                }
            }
            catch {
                $allUserFailure = Get-KagongCollectionFailure -Exception $_.Exception
                if ($allUserFailure.status -eq 'permissionDenied') {
                    $allUserPermissionLimited = $true
                    $active = $null
                }
            }
        }
        catch {
            $failure = Get-KagongCollectionFailure -Exception $_.Exception
            return New-KagongObservation -Id 'network.vpn' -Category network `
                -Status $failure.status -Confidence verified -Source 'Get-VpnConnection' -CollectionMethod api `
                -Value $null -Error $failure.message -ErrorCode $failure.code
        }
    }

    if ($adapterCmd) {
        try {
            $adapters = @(Get-NetAdapter -ErrorAction Stop)
            $signals = @(
                $adapters | Where-Object {
                    $_.Name -match 'vpn|wireguard|openvpn|tunnel|tap|ppp|ikev2|sstp|l2tp' -or
                    $_.InterfaceDescription -match 'vpn|wireguard|openvpn|tunnel|tap|ppp|ikev2|sstp|l2tp'
                }
            )
            $adapterSignals = $signals.Count
        }
        catch {
            if (-not $vpnCmd) {
                $failure = Get-KagongCollectionFailure -Exception $_.Exception
                return New-KagongObservation -Id 'network.vpn' -Category network `
                    -Status $failure.status -Confidence heuristic -Source 'Get-NetAdapter' -CollectionMethod heuristic `
                    -Value $null -Error $failure.message -ErrorCode $failure.code
            }
        }
    }

    return New-KagongObservation -Id 'network.vpn' -Category network `
        -Status observed -Confidence verified -Source 'Get-VpnConnection;Get-NetAdapter' -CollectionMethod derived `
        -Value ([PSCustomObject]@{
            vpnConnectionApiAvailable = [bool]$vpnCmd
            configuredConnectionCount = $configured
            activeConnectionCount = $active
            adapterSignalCount = $adapterSignals
            allUserScopePermissionLimited = [bool]$allUserPermissionLimited
        })
}

function Get-KagongListenersObservation {
    [CmdletBinding()]
    param()

    $tcpCmd = Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue
    $udpCmd = Get-Command Get-NetUDPEndpoint -ErrorAction SilentlyContinue
    if (-not $tcpCmd -and -not $udpCmd) {
        return New-KagongObservation -Id 'network.listeners' -Category network `
            -Status unsupported -Confidence verified -Source 'Get-NetTCPConnection;Get-NetUDPEndpoint' -CollectionMethod api `
            -Value $null -Error 'Listener APIs are unavailable' -ErrorCode 'api.unsupported'
    }

    try {
        $tcpListeners = @()
        $udpListeners = @()
        if ($tcpCmd) {
            $tcpListeners = @(Get-NetTCPConnection -State Listen -ErrorAction Stop)
        }
        if ($udpCmd) {
            $udpListeners = @(Get-NetUDPEndpoint -ErrorAction Stop)
        }

        $wildcardTcp = @(
            $tcpListeners | Where-Object {
                $_.LocalAddress -in @('0.0.0.0', '::', '*')
            }
        ).Count
        $wildcardUdp = @(
            $udpListeners | Where-Object {
                $_.LocalAddress -in @('0.0.0.0', '::', '*')
            }
        ).Count

        return New-KagongObservation -Id 'network.listeners' -Category network `
            -Status observed -Confidence verified -Source 'Get-NetTCPConnection;Get-NetUDPEndpoint' -CollectionMethod api `
            -Value ([PSCustomObject]@{
                tcpListeningCount = $tcpListeners.Count
                udpListeningCount = $udpListeners.Count
                wildcardTcpListenerCount = $wildcardTcp
                wildcardUdpListenerCount = $wildcardUdp
            })
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'network.listeners' -Category network `
            -Status $failure.status -Confidence verified -Source 'Get-NetTCPConnection;Get-NetUDPEndpoint' -CollectionMethod api `
            -Value $null -Error $failure.message -ErrorCode $failure.code
    }
}

function Get-KagongSharingObservation {
    [CmdletBinding()]
    param()

    try {
        $fileSharingService = $null
        $remoteDesktopService = $null
        $rdpConnectionsAllowed = $null
        $serviceCmd = Get-Command Get-Service -ErrorAction SilentlyContinue

        if ($serviceCmd) {
            $serviceResults = @{}
            try {
                foreach ($service in @(Get-Service -Name 'LanmanServer', 'TermService' -ErrorAction Stop)) {
                    $serviceResults[[string]$service.Name] = [string]$service.Status
                }
            }
            catch {
            }

            if ($serviceResults.ContainsKey('LanmanServer')) {
                $fileSharingService = [string]$serviceResults['LanmanServer'] -eq 'Running'
            }
            if ($serviceResults.ContainsKey('TermService')) {
                $remoteDesktopService = [string]$serviceResults['TermService'] -eq 'Running'
            }
        }

        try {
            $terminalServer = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name 'fDenyTSConnections' -ErrorAction Stop
            if ($null -ne $terminalServer.fDenyTSConnections) {
                $rdpConnectionsAllowed = ([int]$terminalServer.fDenyTSConnections -eq 0)
            }
        }
        catch {
        }

        if ($null -eq $fileSharingService -and $null -eq $remoteDesktopService -and $null -eq $rdpConnectionsAllowed) {
            return New-KagongObservation -Id 'network.sharing' -Category network `
                -Status unknown -Confidence verified -Source 'Get-Service;Registry' -CollectionMethod derived `
                -Value $null -Error 'Sharing-related service and registry state could not be collected' -ErrorCode 'collection.unknown'
        }

        return New-KagongObservation -Id 'network.sharing' -Category network `
            -Status observed -Confidence verified -Source 'Get-Service;Registry' -CollectionMethod derived `
            -Value ([PSCustomObject]@{
                fileSharingServiceRunning = $fileSharingService
                remoteDesktopServiceRunning = $remoteDesktopService
                remoteDesktopConnectionsAllowed = $rdpConnectionsAllowed
            })
    }
    catch {
        $failure = Get-KagongCollectionFailure -Exception $_.Exception
        return New-KagongObservation -Id 'network.sharing' -Category network `
            -Status $failure.status -Confidence verified -Source 'Get-Service;Registry' -CollectionMethod derived `
            -Value $null -Error $failure.message -ErrorCode $failure.code
    }
}

function Get-KagongWindowsObservations {
    [CmdletBinding()]
    param()

    $observations = @()
    $collectors = @(
        @{ Id = 'device.firewall'; Name = 'Get-KagongFirewallObservation'; Category = 'device'; Source = 'Get-NetFirewallProfile' }
        @{ Id = 'network.connection-profile'; Name = 'Get-KagongNetworkProfileObservation'; Category = 'network'; Source = 'Get-NetConnectionProfile' }
        @{ Id = 'network.dns'; Name = 'Get-KagongDnsObservation'; Category = 'network'; Source = 'Get-DnsClientServerAddress' }
        @{ Id = 'device.defender'; Name = 'Get-KagongDefenderObservation'; Category = 'device'; Source = 'Get-MpComputerStatus' }
        @{ Id = 'wireless.connection'; Name = 'Get-KagongWirelessConnectionObservation'; Category = 'wireless'; Source = 'Get-NetAdapter' }
        @{ Id = 'wireless.active-profile'; Name = 'Get-KagongNetshWirelessObservation'; Category = 'wireless'; Source = 'netsh wlan' }
        @{ Id = 'wireless.mac-randomization'; Name = 'Get-KagongMacRandomizationObservation'; Category = 'wireless'; Source = 'Get-NetAdapter;Get-NetAdapterAdvancedProperty' }
        @{ Id = 'network.interfaces'; Name = 'Get-KagongNetworkInterfacesObservation'; Category = 'network'; Source = 'Get-NetAdapter' }
        @{ Id = 'network.routing'; Name = 'Get-KagongRoutingObservation'; Category = 'network'; Source = 'Get-NetRoute' }
        @{ Id = 'network.vpn'; Name = 'Get-KagongVpnObservation'; Category = 'network'; Source = 'Get-VpnConnection;Get-NetAdapter' }
        @{ Id = 'network.listeners'; Name = 'Get-KagongListenersObservation'; Category = 'network'; Source = 'Get-NetTCPConnection;Get-NetUDPEndpoint' }
        @{ Id = 'network.sharing'; Name = 'Get-KagongSharingObservation'; Category = 'network'; Source = 'Get-Service;Registry' }
    )

    foreach ($collector in $collectors) {
        try {
            $observations += & $collector.Name -ErrorAction Stop
        }
        catch {
            $failure = Get-KagongCollectionFailure -Exception $_.Exception
            $observations += New-KagongObservation `
                -Id $collector.Id `
                -Category $collector.Category `
                -Status $failure.status `
                -Confidence verified `
                -Source $collector.Source `
                -CollectionMethod api `
                -Value $null `
                -Error $failure.message `
                -ErrorCode $failure.code
        }
    }
    return $observations
}
