# JSON report contract

The first public schema is `1.0`.

## Report

| Field | Type | Meaning |
|---|---|---|
| `schemaVersion` | string | Contract version |
| `generatedAt` | ISO 8601 string | UTC collection time |
| `application` | object | Name and application version |
| `platform` | object | Platform name, OS version and PowerShell version |
| `collectionStatus` | `complete` or `partial` | Whether every observation was collected |
| `observations` | array | Normalized collection observations |
| `findings` | array | Evaluated security findings |

## Observation

| Field | Type | Meaning |
|---|---|---|
| `id` | string | Stable observation identifier |
| `category` | `network`, `wireless` or `device` | Stable category |
| `status` | `observed`, `unavailable` or `unsupported` | Collection result |
| `confidence` | `verified` or `heuristic` | Evidence reliability |
| `source` | string | Stable cmdlet or API name |
| `value` | object, scalar or null | Redacted normalized value |
| `error` | string or null | Collection error, if available |

## Finding

| Field | Type | Meaning |
|---|---|---|
| `id` | string | Stable finding identifier |
| `category` | `network`, `wireless` or `device` | Stable category |
| `status` | `PASS`, `WARN`, `FAIL`, `INFO` or `UNKNOWN` | Result |
| `title` | string | Human-readable title |
| `description` | string | Check description |
| `observedValue` | object, scalar or null | Redacted observed value |
| `evidenceSource` | string | Data source |
| `implication` | string | Security implication |
| `recommendation` | string | Actionable recommendation |
| `confidence` | `verified` or `heuristic` | Evidence reliability |

Missing observations must produce `UNKNOWN` or `INFO`. They must not produce `FAIL`.
