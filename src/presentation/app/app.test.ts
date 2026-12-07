import { describe, expect, test } from 'vitest';
import { auditErrorMessage } from './app-utils';

describe('desktop app errors', () => {
  test('uses explicit collector errors', () => {
    expect(auditErrorMessage(new Error('PowerShell failed'))).toBe('PowerShell failed');
    expect(auditErrorMessage('Invalid report')).toBe('Invalid report');
  });

  test('uses an actionable fallback for unknown errors', () => {
    expect(auditErrorMessage(null)).toBe('The local audit could not be completed.');
  });
});
