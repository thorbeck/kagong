# Limitations

The MVP is a read-only observation tool. It does not scan other devices, intercept traffic or change system settings.

## Collection

- The MVP does not require administrator privileges.
- A capability may be unavailable because Windows edition, policy or permissions differ.
- Permission-restricted checks are reported as `permissionDenied` instead of `unavailable`.
- `netsh wlan` output is localized and may require a compatible fallback.
- Active wireless authentication parsing remains heuristic when native structured WLAN fields are unavailable.
- MAC-randomization relies on available adapter and property signals; platform-wide settings may not be exposed consistently.
- DNS privacy and public-IP routing are not checked.
- VPN checks prioritize explicit session evidence. Adapter-only signals remain ambiguous.
- Listener checks report local endpoint counts only.
- Sharing checks report local configuration context only.

## Evaluation

- A PASS result describes a checked local condition only.
- A finding does not prove that a network is safe.
- Private network, open wireless and Defender signature findings use conservative rules.
- The 7-day Defender signature threshold is a configurable policy assumption, not an absolute guarantee.

## Privacy

- The report does not include SSIDs, BSSIDs, MAC addresses, hostnames or IP addresses.
- DNS server addresses are omitted. Only DNS configuration and server count are retained.
- VPN profile names are omitted by default.
- The tool makes no external network request.
- HTML uses inline styles and no script or remote resource.
