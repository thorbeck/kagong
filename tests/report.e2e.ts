import { expect, test } from '@playwright/test';

test('renders an accessible offline-style report and keeps embedded text inert', async ({ page }) => {
  await page.goto('/');

  const report = page.locator('kagong-report');
  await expect(report).toBeVisible();

  await expect(page.getByRole('heading', { name: 'Connection overview' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Security findings' })).toBeVisible();
  await expect(page.getByText('No overall security score is assigned')).toBeVisible();
  await expect(page.getByText('<img src=x onerror=alert(1)>')).toBeVisible();
  await expect(page.locator('kagong-report img')).toHaveCount(0);

  await page.getByText('Technical evidence').click();
  await expect(page.getByText('Finding', { exact: true })).toBeVisible();
});
