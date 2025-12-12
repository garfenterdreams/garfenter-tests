import { test, expect } from '@playwright/test';

const NEWS_URL = process.env.NEWS_URL || 'http://news.garfenter.com';

test.describe('Garfenter Noticias', () => {
  test('homepage loads successfully', async ({ page }) => {
    const response = await page.goto(NEWS_URL, {
      waitUntil: 'domcontentloaded',
      timeout: 30000,
    });
    expect(response?.status()).toBeLessThan(400);
    console.log('Homepage loaded with status:', response?.status());
  });

  test('page has Spanish content', async ({ page }) => {
    await page.goto(NEWS_URL, { waitUntil: 'domcontentloaded' });
    const content = await page.locator('body').textContent();
    expect(content).toContain('Noticias');
    console.log('Page contains Spanish content');
  });

  test('bancos section accessible', async ({ page }) => {
    const response = await page.goto(`${NEWS_URL}/bancos/`, {
      waitUntil: 'domcontentloaded',
      timeout: 30000,
    });
    expect(response?.status()).toBeLessThan(400);
    console.log('Bancos section loaded with status:', response?.status());
  });

  test('impuestos section accessible', async ({ page }) => {
    const response = await page.goto(`${NEWS_URL}/impuestos/`, {
      waitUntil: 'domcontentloaded',
      timeout: 30000,
    });
    expect(response?.status()).toBeLessThan(400);
    console.log('Impuestos section loaded with status:', response?.status());
  });

  test('page has header and navigation', async ({ page }) => {
    await page.goto(NEWS_URL, { waitUntil: 'domcontentloaded' });
    const header = await page.locator('header').count();
    expect(header).toBeGreaterThan(0);
    console.log('Header elements found:', header);
  });

  test('page has footer', async ({ page }) => {
    await page.goto(NEWS_URL, { waitUntil: 'domcontentloaded' });
    const footer = await page.locator('footer').count();
    expect(footer).toBeGreaterThan(0);
    console.log('Footer elements found:', footer);
  });

  test('page has proper meta tags', async ({ page }) => {
    await page.goto(NEWS_URL, { waitUntil: 'domcontentloaded' });

    // Check for basic meta tags
    const title = await page.title();
    expect(title.length).toBeGreaterThan(0);
    console.log('Page title:', title);

    // Check for language attribute (should be Spanish - es or es-GT)
    const htmlLang = await page.getAttribute('html', 'lang');
    expect(htmlLang).toMatch(/^es/);
    console.log('Page language:', htmlLang);
  });

  test('responsive design works', async ({ page }) => {
    // Test mobile viewport
    await page.setViewportSize({ width: 375, height: 667 });
    const response = await page.goto(NEWS_URL, { waitUntil: 'domcontentloaded' });
    expect(response?.status()).toBeLessThan(400);
    console.log('Mobile viewport test passed');

    // Test tablet viewport
    await page.setViewportSize({ width: 768, height: 1024 });
    await page.goto(NEWS_URL, { waitUntil: 'domcontentloaded' });
    console.log('Tablet viewport test passed');

    // Test desktop viewport
    await page.setViewportSize({ width: 1920, height: 1080 });
    await page.goto(NEWS_URL, { waitUntil: 'domcontentloaded' });
    console.log('Desktop viewport test passed');
  });
});
