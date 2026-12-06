# Security checks

SSIDious uses conservative, deterministic checks for the MVP.

## Firewall

- `PASS`: all Windows Firewall profiles report enabled.
- `FAIL`: at least one profile reports disabled.
- `UNKNOWN`: the firewall observation is unavailable or unsupported.

## Network profile

- `PASS`: Windows reports a Public network category.
- `WARN`: Windows reports a Private network category.
- `INFO`: no Public or Private category is identified.
- `UNKNOWN`: network profile collection is unavailable.

The network category describes Windows configuration. It does not prove that the network is safe.

## DNS

- `PASS`: at least one DNS server is configured.
- `WARN`: no DNS server is configured.
- `UNKNOWN`: DNS server collection is unavailable.

## Microsoft Defender

- `FAIL`: real-time protection is disabled.
- `WARN`: Defender signatures are older than 7 days.
- `PASS`: real-time protection is enabled and signatures are 7 days old or newer.
- `UNKNOWN`: protection or signature age is unavailable.

## Wireless authentication

- `PASS`: the active profile reports WPA2 or WPA3.
- `WARN`: the active profile reports Open or no classified encryption.
- `UNKNOWN`: WLAN data cannot be collected or parsed.

Wireless parsing is heuristic in the MVP. SSIDs, BSSIDs and MAC addresses are never included.

## MAC randomization configuration

- `INFO`: randomization-related configuration signals were collected.
- `UNKNOWN`: randomization support or configuration could not be verified reliably.

Locally administered MAC-address format is reported as context only. It is not treated as proof that randomization is enabled.

## Firewall default inbound policy

- `PASS`: no firewall profile reports default inbound action `Allow`.
- `WARN`: at least one firewall profile reports default inbound action `Allow`.
- `UNKNOWN`: firewall profile policy details are unavailable.

## Interfaces and routing

- `INFO`: interface and default-route summary is available.
- `UNKNOWN`: route or interface state cannot be verified reliably.

These checks are contextual. They do not prove internet reachability or security.

## VPN-related observations

- `INFO`: Windows VPN APIs report an active VPN connection.
- `INFO`: no active VPN evidence is reported by Windows VPN APIs.
- `UNKNOWN`: only adapter heuristics are present, or VPN state is unavailable.

Virtual or tunnel adapter presence is not treated as proof of an active VPN tunnel.

## Listening services

- `INFO`: local listener counts are reported.
- `UNKNOWN`: listener data is unavailable.

Listening ports are treated as local context only. They are not treated as proof of remote accessibility.

## Sharing and remote-access configuration

- `WARN`: sharing or remote-desktop settings indicate potentially broader exposure.
- `INFO`: no elevated sharing/remote-access signal was observed.
- `UNKNOWN`: sharing configuration could not be collected reliably.
