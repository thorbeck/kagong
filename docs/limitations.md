# Limitations

The MVP is a read-only observation tool. It does not scan other devices, intercept traffic or change system settings.

## Collection

- The MVP does not require administrator privileges.
- A capability may be unavailable because Windows edition, policy or permissions differ.
- Permission-restricted checks are reported as `permissionDenied` instead of `unavailable`.
- `netsh wlan` output is localized and may require a compatible fallback.
- Active wireless security is heuristic until a native WLAN API is implemented.
- MAC-address randomization is not checked.
- DNS privacy and public-IP routing are not checked.
- No VPN, listener or remote-service verdict is included.

## Evaluation

- A PASS result describes a checked local condition only.
- A finding does not prove that a network is safe.
- Private network, open wireless and Defender signature findings use conservative rules.
- The 7-day Defender signature threshold is a configurable policy assumption, not an absolute guarantee.

## Privacy

- The report does not include SSIDs, BSSIDs, MAC addresses, hostnames or IP addresses.
- DNS server addresses are omitted. Only DNS configuration and server count are retained.
- The tool makes no external network request.
- HTML uses inline styles and no script or remote resource.
