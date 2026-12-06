import type {
  Finding,
  KagongReport,
  Observation,
  ObservationCategory
} from '../report-contract';

export function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

export function parseReportJson(text: string): KagongReport | null {
  let value: unknown;
  try {
    value = JSON.parse(text);
  }
  catch {
    return null;
  }

  if (!isRecord(value)) return null;
  if (typeof value.schemaVersion !== 'string') return null;
  if (typeof value.generatedAt !== 'string') return null;
  if (!isRecord(value.application) || !isRecord(value.platform) || !isRecord(value.collector)) return null;
  if (!Array.isArray(value.observations) || !Array.isArray(value.findings)) return null;
  if (!isRecord(value.collection) || !isRecord(value.privacy)) return null;
  if (value.schemaVersion !== '1.2') return null;
  if (value.collectionStatus !== 'complete' && value.collectionStatus !== 'partial') return null;

  const observationStatuses = new Set(['observed', 'unknown', 'unavailable', 'unsupported', 'permissionDenied']);
  const findingStatuses = new Set(['PASS', 'WARN', 'FAIL', 'INFO', 'UNKNOWN']);
  const categories = new Set(['network', 'wireless', 'device']);
  const methods = new Set(['api', 'command', 'heuristic', 'derived']);

  for (const observation of value.observations) {
    if (!isRecord(observation)) return null;
    if (!categories.has(String(observation.category))) return null;
    if (!observationStatuses.has(String(observation.status))) return null;
    if (!methods.has(String(observation.collectionMethod))) return null;
  }
  for (const finding of value.findings) {
    if (!isRecord(finding)) return null;
    if (!categories.has(String(finding.category))) return null;
    if (!findingStatuses.has(String(finding.status))) return null;
  }

  return value as unknown as KagongReport;
}

export function safeText(value: unknown, fallback = 'Not available'): string {
  if (typeof value === 'string') return value.length > 0 ? value : fallback;
  if (typeof value === 'number' || typeof value === 'boolean') return String(value);
  if (value === null || value === undefined) return fallback;

  try {
    return JSON.stringify(value, null, 2) ?? fallback;
  }
  catch {
    return fallback;
  }
}

export function formatValue(value: unknown): string {
  if (value === null) return 'null';
  if (typeof value === 'string') return value;
  if (typeof value === 'number' || typeof value === 'boolean') return String(value);

  try {
    return JSON.stringify(value, null, 2) ?? 'Not available';
  }
  catch {
    return 'Not available';
  }
}

export function formatDate(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  return new Intl.DateTimeFormat(undefined, {
    dateStyle: 'medium',
    timeStyle: 'long'
  }).format(date);
}

const findingStatusRank: Record<Finding['status'], number> = {
  FAIL: 0,
  WARN: 1,
  UNKNOWN: 2,
  INFO: 3,
  PASS: 4
};

const recommendationRank: Record<Finding['recommendationDetail']['priority'], number> = {
  high: 0,
  medium: 1,
  low: 2
};

export function sortFindings(findings: Finding[]): Finding[] {
  return [...findings].sort((left, right) => {
    const statusDifference =
      (findingStatusRank[left.status] ?? 99) - (findingStatusRank[right.status] ?? 99);
    if (statusDifference !== 0) return statusDifference;

    const priorityDifference =
      (recommendationRank[left.recommendationDetail?.priority] ?? 99)
      - (recommendationRank[right.recommendationDetail?.priority] ?? 99);
    if (priorityDifference !== 0) return priorityDifference;

    return left.title.localeCompare(right.title);
  });
}

export function groupObservations(
  observations: Observation[]
): Record<ObservationCategory, Observation[]> {
  const groups: Record<ObservationCategory, Observation[]> = {
    network: [],
    wireless: [],
    device: []
  };

  for (const observation of observations) {
    if (observation.category in groups) {
      groups[observation.category].push(observation);
    }
  }
  return groups;
}
