import { describe, expect, test } from 'vitest';
import type { Finding, KagongReport } from '../report-contract';
import { parseReportJson, sortFindings } from './report-utils';

function finding(status: Finding['status'], priority: 'high' | 'medium' | 'low', title: string): Finding {
  return {
    id: `finding-${title}`,
    category: 'network',
    status,
    title,
    description: 'Test description',
    observedValue: null,
    evidenceSource: 'test',
    implication: 'Test implication',
    recommendation: 'Test recommendation',
    confidence: 'verified',
    verification: 'verified',
    observationStatus: 'observed',
    evaluation: {
      observed: 'Test observed',
      verifiedBy: 'Test source',
      whyItMatters: 'Test implication',
      context: 'Test context',
      conclusion: 'definitive',
      userAction: 'Test recommendation'
    },
    evidence: {
      source: 'test',
      method: 'api',
      observationIds: ['network.test'],
      verification: 'verified'
    },
    recommendationDetail: {
      id: `finding-${title}-recommendation`,
      priority,
      text: 'Test recommendation'
    }
  };
}

describe('report utilities', () => {
  test('prioritizes fail and warn findings before unknown and pass findings', () => {
    const findings = [
      finding('PASS', 'low', 'Pass'),
      finding('UNKNOWN', 'high', 'Unknown'),
      finding('WARN', 'medium', 'Warn'),
      finding('FAIL', 'low', 'Fail')
    ];

    expect(sortFindings(findings).map(item => item.status)).toEqual([
      'FAIL',
      'WARN',
      'UNKNOWN',
      'PASS'
    ]);
  });

  test('uses recommendation priority as a secondary finding priority', () => {
    const findings = [
      finding('WARN', 'low', 'Low'),
      finding('WARN', 'high', 'High'),
      finding('WARN', 'medium', 'Medium')
    ];

    expect(sortFindings(findings).map(item => item.title)).toEqual([
      'High',
      'Medium',
      'Low'
    ]);
  });

  test('accepts only a structurally readable report contract', () => {
    expect(parseReportJson('not-json')).toBeNull();
    expect(parseReportJson('{"schemaVersion":"1.2"}')).toBeNull();
    expect(parseReportJson(JSON.stringify({
      schemaVersion: '1.2',
      generatedAt: '2026-12-06T06:00:00Z',
      application: { name: 'Kagong', version: '0.1.0' },
      platform: { name: 'Windows', family: 'windows', version: '10', powershell: '5.1' },
      collector: { name: 'test', version: '1.2', isElevated: false },
      collectionStatus: 'complete',
      collection: { status: 'complete', limitations: [], errors: [] },
      privacy: { profile: 'test', redactedFields: [], containsSensitiveIdentifiers: false },
      observations: [{ category: 'network', status: 'unknownValue', collectionMethod: 'api' }],
      findings: []
    }))).toBeNull();

    const report = parseReportJson(JSON.stringify({
      schemaVersion: '1.2',
      generatedAt: '2026-12-06T06:00:00Z',
      application: { name: 'Kagong', version: '0.1.0' },
      platform: { name: 'Windows', family: 'windows', version: '10', powershell: '5.1' },
      collector: { name: 'test', version: '1.2', isElevated: false },
      collectionStatus: 'complete',
      collection: { status: 'complete', limitations: [], errors: [] },
      privacy: { profile: 'test', redactedFields: [], containsSensitiveIdentifiers: false },
      observations: [],
      findings: []
    } satisfies KagongReport));

    expect(report?.schemaVersion).toBe('1.2');
  });
});
