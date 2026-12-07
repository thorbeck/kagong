import { describe, expect, test } from 'vitest';
import { auditErrorMessage, updateCheckErrorMessage, updatePromptMessage } from './app-utils';

describe('desktop app errors', () => {
  test('uses explicit collector errors', () => {
    expect(auditErrorMessage(new Error('PowerShell failed'))).toBe('PowerShell failed');
    expect(auditErrorMessage('Invalid report')).toBe('Invalid report');
  });

  test('uses an actionable fallback for unknown errors', () => {
    expect(auditErrorMessage(null)).toBe('The local audit could not be completed.');
  });

  test('formats update check errors consistently', () => {
    expect(updateCheckErrorMessage(new Error('Network unavailable'))).toBe(
      'Could not check for updates: Network unavailable'
    );
    expect(updateCheckErrorMessage('Server timed out')).toBe(
      'Could not check for updates: Server timed out'
    );
    expect(updateCheckErrorMessage(undefined)).toBe('Could not check for updates right now.');
  });

  test('formats update prompt text with both versions', () => {
    expect(updatePromptMessage('0.1.0', '0.2.0')).toBe(
      'Kagong 0.2.0 is available (current version: 0.1.0). Do you want to download and install it now?'
    );
  });
});
