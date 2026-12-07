# kagong

A lightweight, privacy-first network security auditor for travellers, developers and anyone connecting to untrusted networks.

## Philosophy

Public networks should be treated as untrusted infrastructure, not necessarily malicious infrastructure.

kagong helps users understand their current network connection, evaluate their device's security posture and identify actionable improvements without encouraging paranoia or providing false assurances.

The objective is informed awareness, not absolute security.

## Core principles

- **Privacy first:** No telemetry, tracking, analytics or unnecessary external requests.
- **Local first:** Collect, process and present information locally.
- **Offline first:** Core functionality must work without internet access.
- **Read-only by default:** Never modify system configuration without explicit user consent.
- **Transparency:** Explain what is being checked, why it matters and what the result means.
- **Evidence over assumptions:** Distinguish verified findings from heuristics and unavailable information.
- **Minimal dependencies:** Prefer native platform capabilities and established web standards.
- **Portability:** Avoid unnecessary installation, background services and runtime requirements.
- **Progressive enhancement:** Advanced capabilities should complement rather than replace basic functionality.
- **Developer experience:** Keep the architecture understandable, maintainable, testable and extensible.

## Non-goals

kagong is not:

- A penetration-testing toolkit.
- A vulnerability scanner for other devices.
- An antivirus or firewall replacement.
- A VPN provider.
- An intrusion detection system.
- A guarantee that a network is safe.
- A tool for monitoring other network users.

The application must not actively probe other devices, intercept traffic or attempt to exploit vulnerabilities.

## Architecture

Separate platform-specific data collection from platform-independent analysis and presentation.

### Collectors

Platform-specific collectors retrieve information using native operating system capabilities.

Initial implementation:

- Windows
- PowerShell
- Native Windows commands and APIs

Potential future platforms:

- macOS
- Linux

Collectors should produce structured, versioned JSON rather than presentation-specific output.

### Analysis

Collected observations are evaluated against explicit, documented security recommendations.

Analysis should be deterministic, independently testable and separated from data acquisition where practical.

### Presentation

Use established web standards:

- Semantic HTML
- Modern CSS
- TypeScript
- Native browser APIs
- Web Components where justified

Avoid frontend frameworks and third-party dependencies unless a concrete requirement justifies their introduction.

The initial interface is delivered as a self-contained HTML report that can be opened directly in a browser.

The Windows desktop application uses Tauri v2 and the same report component. The native layer runs the existing local PowerShell audit and passes the versioned report to the web interface.

## Security checks

Potential checks include:

### Wireless connection

- Connection status
- SSID
- Authentication protocol
- Encryption cipher
- Wireless protocol
- Frequency band
- Signal strength
- MAC address randomization
- Automatic connection configuration

### Device security

- Firewall status
- Active firewall profile
- Default inbound and outbound policies
- Antivirus status
- Real-time protection
- Security signature freshness

### Network configuration

- Public or private network profile
- Network interfaces
- Default routes
- DNS configuration
- VPN detection
- Listening services
- File sharing
- Remote desktop configuration

### Optional online diagnostics

- Public IP address
- HTTPS connectivity
- Potential VPN routing inconsistencies
- DNS leak diagnostics

Online diagnostics must be explicitly enabled and clearly disclose any external services involved.

## Result classification

Each check must return one of the following statuses:

| Status | Meaning |
|---|---|
| PASS | A defined security recommendation is satisfied. |
| WARN | A potential weakness or improvement has been identified. |
| FAIL | An important security requirement is not satisfied. |
| INFO | An observation without an inherent security judgement. |
| UNKNOWN | Insufficient information to reach a reliable conclusion. |

Missing information must never automatically be interpreted as a failed check.

Heuristic observations must be clearly identified.

Avoid aggregate security scores, percentages and claims that a network is completely safe.

## Reporting

Each finding should include:

- Stable identifier
- Category
- Status
- Human-readable title
- Description
- Observed value, where appropriate
- Evidence source
- Explanation of security implications
- Actionable recommendation, where applicable
- Verification method or confidence classification
- Explicit evaluation explanation fields:
  - what was observed
  - how it was verified
  - why it matters
  - contextual interpretation boundaries
  - whether the conclusion is definitive or heuristic
  - what the user can reasonably do next

Reports must include a schema version and collection timestamp.
The current report contract version is `1.2`.

Collection observations must explicitly distinguish:

- `false` (a collected boolean value)
- `unknown` (data shape cannot be classified reliably)
- `unavailable` (runtime collection failed)
- `unsupported` (capability is not present on the platform)
- `permissionDenied` (access boundary prevented collection)

Sensitive identifiers should be omitted or redacted by default, particularly MAC addresses, BSSIDs, hostnames and IP addresses.

## Error handling

- Individual check failures must not terminate the entire audit.
- Unavailable capabilities must be reported explicitly.
- Unsupported platforms and permission limitations must be handled gracefully.
- Avoid interpreting localized command output where structured APIs are available.
- Never fabricate missing observations.
- Administrator privileges must not be required unless a specific capability genuinely requires them.

## User experience

The interface should be calm, accessible and informative.

Prioritize actionable findings while allowing users to inspect underlying evidence and technical details.

Do not use fear-based language or exaggerate the significance of ordinary network configurations.

The interface must support keyboard navigation, responsive layouts, accessible contrast and reduced-motion preferences.

## Initial scope

The first release should provide:

- A standalone Windows PowerShell collector.
- A versioned JSON report format.
- A human-readable terminal report.
- A self-contained HTML report.
- Documented security checks and limitations.
- Automated tests for parsing and evaluation logic.

Keep the initial implementation deliberately small.

Additional platforms, historical reports, continuous monitoring and remediation are future considerations.

## Guiding principle

Trust the evidence, not the network.

## MVP usage

The MVP runs on Windows with PowerShell 5.1 or later. It does not require administrator privileges.

### Desktop application

Install and launch the Kagong application. Kagong runs the audit automatically, displays the existing report interface, and provides controls to run the audit again or export a self-contained HTML report.

The packaged application has no telemetry and makes no external request. It uses the installed Windows WebView2 runtime and invokes the bundled PowerShell collector locally.

Development requires Node.js, npm, Rust 1.94 or later, and Visual Studio Build Tools with the C++ workload.

```powershell
npm install
npm run tauri dev
```

Build the Windows installer:

```powershell
npm run tauri -- build
```

The installer is written to `src-tauri\target\release\bundle\nsis\`.

Downloadable desktop builds are published in GitHub Releases:

- https://github.com/thorbeck/kagong/releases

On startup, the app checks the latest stable release metadata and can prompt to download and install an update.

Maintainer release and update setup:

1. Generate updater keys once:

   ```powershell
   npm run tauri signer generate -- -w "$HOME\.tauri\kagong.key"
   ```

2. Add the public key content to `src-tauri\tauri.conf.json` as `plugins.updater.pubkey`.
3. Configure repository secrets:
   - `TAURI_SIGNING_PRIVATE_KEY` (path or private key content)
   - `TAURI_SIGNING_PRIVATE_KEY_PASSWORD` (optional)
4. Create and push a stable tag (for example `v0.2.0`) to trigger `.github/workflows/release-desktop.yml`.

The workflow publishes installer assets and `latest.json` metadata used by the in-app updater.

### PowerShell and portable report

The command-line workflow remains available without the desktop application.

```powershell
powershell.exe -NoProfile -File .\scripts\Invoke-Kagong.ps1
```

Create a JSON or HTML report:

```powershell
powershell.exe -NoProfile -File .\scripts\Invoke-Kagong.ps1 `
  -JsonPath .\report.json `
  -HtmlPath .\report.html
```

Create and open the HTML report in one command:

```powershell
powershell.exe -NoProfile -File .\scripts\Invoke-Kagong.ps1 `
  -HtmlPath .\report.html `
  -OpenHtml
```

The HTML report is self-contained. It contains inline CSS and JavaScript and makes no external request.
The report interface source is in `src/presentation/report/`. Build the portable bundle with `npm run build:report`.

The collector currently checks:

- Active wireless connection context and wireless authentication/cipher (heuristic when native WLAN data is unavailable)
- MAC-randomization configuration signals
- Firewall enablement and default profile policy context
- Network profile category
- Microsoft Defender real-time protection and signature age
- Interface and default-route summary
- DNS configuration summary
- VPN-related session evidence and adapter-signal ambiguity
- Local listener counts plus sharing/remote-access configuration context

Unsupported, unknown and permission-limited observations are reported explicitly per capability.

The project makes no external network request. It does not change system configuration.
