# JSON report contract

The current schema is `1.2`.

Canonical schema file:
- [`kagong-report-1.2.schema.json`](./schema/kagong-report-1.2.schema.json)

## Design goals

- Keep raw observations separate from evaluated findings.
- Keep stable identifiers for observations and findings.
- Distinguish boolean `false` from missing or inaccessible data.
- Distinguish `unknown`, `unavailable`, `unsupported`, and `permissionDenied`.
- Keep cross-platform extension simple (`platform.family`) without speculative abstraction layers.

## Report envelope

| Field | Type | Meaning |
|---|---|---|
| `schemaVersion` | `1.2` | Contract version |
| `generatedAt` | ISO 8601 string | UTC collection time |
| `application` | object | Name and application version |
| `platform` | object | Platform metadata (`name`, `family`, `version`, `powershell`) |
| `collector` | object | Collector identity and privilege context |
| `collectionStatus` | `complete` or `partial` | Summary collection result |
| `collection` | object | Structured limitations and errors |
| `privacy` | object | Redaction policy and sensitive-data declaration |
| `observations` | array | Raw collection observations |
| `findings` | array | Evaluated security findings |

## Observation contract

| Field | Type | Meaning |
|---|---|---|
| `id` | string | Stable observation identifier |
| `category` | `network`, `wireless`, `device` | Domain category |
| `status` | `observed`, `unknown`, `unavailable`, `unsupported`, `permissionDenied` | Collection availability state |
| `confidence` / `verification` | `verified` or `heuristic` | Reliability classification |
| `evaluation` | object | Explicit reasoning record: observed evidence, verification method, impact, context, conclusion type, and user action |
| `source` | string | API/cmdlet/command identifier |
| `collectionMethod` | `api`, `command`, `heuristic`, `derived` | Evidence collection method |
| `value` | object/scalar/array/null | Redacted normalized value |
| `error` | string or null | Error message if collection did not succeed |
| `errorCode` | string or null | Stable machine-readable error code |
| `redactedFields` | string[] | Fields withheld for privacy |

### Important distinction

- `false` is represented as boolean data in `value` (for example `allEnabled: false`).
- `unknown`, `unavailable`, `unsupported`, and `permissionDenied` are represented by `status`.

## Finding contract

| Field | Type | Meaning |
|---|---|---|
| `id` | string | Stable finding identifier |
| `category` | `network`, `wireless`, `device` | Domain category |
| `status` | `PASS`, `WARN`, `FAIL`, `INFO`, `UNKNOWN` | Security result |
| `observationStatus` | observation status enum | Upstream collection state |
| `title` | string | Human-readable title |
| `description` | string | Deterministic check description |
| `observedValue` | object/scalar/array/null | Redacted source value |
| `evidenceSource` | string | Primary evidence source |
| `evidence` | object | Source, method, observation IDs, verification |
| `implication` | string | Security implication |
| `recommendation` | string | Action text |
| `recommendationDetail` | object | Stable recommendation ID, priority, text |
| `confidence` / `verification` | `verified` or `heuristic` | Reliability classification |

Missing observations must produce `UNKNOWN` or `INFO`. They must not produce `FAIL`.

### Evaluation explanation fields

Each finding now includes an `evaluation` object:

- `observed`: what was observed
- `verifiedBy`: how the observation was verified
- `whyItMatters`: why it matters
- `context`: contextual interpretation boundaries
- `conclusion`: `definitive` or `heuristic`
- `userAction`: what the user can reasonably do next

## Collection limitations and errors

`collection.limitations` and `collection.errors` use a shared issue object:

- `observationId`
- `kind`: `unknown`, `unavailable`, `unsupported`, `permissionDenied`
- `message`
- `source`
- `code`

Use `limitations` for capability/permission boundaries. Use `errors` for runtime collection failures and parsing uncertainty.

## Privacy

The default profile redacts network and device identifiers that can expose identity or location context. The contract requires explicit `privacy.redactedFields` so consumers can reason about intentional omissions.
