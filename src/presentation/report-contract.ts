export type CollectionStatus = 'complete' | 'partial';
export type ObservationCategory = 'network' | 'wireless' | 'device';
export type Verification = 'verified' | 'heuristic';
export type ObservationStatus =
  | 'observed'
  | 'unknown'
  | 'unavailable'
  | 'unsupported'
  | 'permissionDenied';
export type CollectionMethod = 'api' | 'command' | 'heuristic' | 'derived';
export type FindingStatus = 'PASS' | 'WARN' | 'FAIL' | 'INFO' | 'UNKNOWN';
export type EvaluationConclusion = 'definitive' | 'heuristic';
export type CollectionIssueKind =
  | 'unknown'
  | 'unavailable'
  | 'unsupported'
  | 'permissionDenied';
export type RecommendationPriority = 'high' | 'medium' | 'low';

export interface KagongReport {
  schemaVersion: '1.2';
  generatedAt: string;
  application: {
    name: string;
    version: string;
  };
  platform: {
    name: string;
    family: string;
    version: string;
    powershell: string;
  };
  collector: {
    name: string;
    version: string;
    isElevated: boolean;
  };
  collectionStatus: CollectionStatus;
  collection: {
    status: CollectionStatus;
    limitations: CollectionIssue[];
    errors: CollectionIssue[];
  };
  privacy: {
    profile: string;
    redactedFields: string[];
    containsSensitiveIdentifiers: boolean;
  };
  observations: Observation[];
  findings: Finding[];
}

export interface CollectionIssue {
  observationId: string;
  kind: CollectionIssueKind;
  message: string;
  source: string;
  code: string | null;
}

export interface Observation {
  id: string;
  category: ObservationCategory;
  status: ObservationStatus;
  confidence: Verification;
  verification: Verification;
  source: string;
  collectionMethod: CollectionMethod;
  value: unknown;
  error: string | null;
  errorCode: string | null;
  redactedFields: string[];
}

export interface Finding {
  id: string;
  category: ObservationCategory;
  status: FindingStatus;
  title: string;
  description: string;
  observedValue: unknown;
  evidenceSource: string;
  implication: string;
  recommendation: string;
  confidence: Verification;
  verification: Verification;
  observationStatus: ObservationStatus;
  evaluation: {
    observed: string;
    verifiedBy: string;
    whyItMatters: string;
    context: string;
    conclusion: EvaluationConclusion;
    userAction: string;
  };
  evidence: {
    source: string;
    method: CollectionMethod;
    observationIds: string[];
    verification: Verification;
  };
  recommendationDetail: {
    id: string;
    priority: RecommendationPriority;
    text: string;
  };
}
