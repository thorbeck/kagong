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
