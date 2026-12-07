export function auditErrorMessage(error: unknown): string {
  if (error instanceof Error) return error.message;
  if (typeof error === 'string' && error.length > 0) return error;
  return 'The local audit could not be completed.';
}

export function updateCheckErrorMessage(error: unknown): string {
  if (error instanceof Error) return `Could not check for updates: ${error.message}`;
  if (typeof error === 'string' && error.length > 0) return `Could not check for updates: ${error}`;
  return 'Could not check for updates right now.';
}

export function updatePromptMessage(currentVersion: string, nextVersion: string): string {
  return `Kagong ${nextVersion} is available (current version: ${currentVersion}). Do you want to download and install it now?`;
}
