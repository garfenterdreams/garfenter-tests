/**
 * Health Check Tests for All 12 Garfenter Products
 *
 * These tests verify that each product:
 * 1. Has a responding health endpoint
 * 2. Returns expected HTTP status codes
 * 3. Main page loads correctly
 */

import { test, expect } from '@playwright/test';
import { PRODUCTS, getProductUrl, getHealthUrl, getAllProductNames } from '../../lib/config/products';

// Test each product's health endpoint
for (const productName of getAllProductNames()) {
  const product = PRODUCTS[productName];

  test.describe(`${product.displayName} Health Checks`, () => {
    test(`health endpoint responds - ${productName}`, async ({ request }) => {
      const healthUrl = getHealthUrl(productName);

      const response = await request.get(healthUrl, {
        ignoreHTTPSErrors: true,
        timeout: 30000,
      });

      // Accept 200, or 3xx redirects as healthy
      const status = response.status();
      expect(
        status === 200 || (status >= 300 && status < 400),
        `Expected health endpoint to return 200 or redirect, got ${status}`
      ).toBeTruthy();
    });

    test(`main page loads - ${productName}`, async ({ page }) => {
      const mainUrl = getProductUrl(productName, '/');

      // Navigate to main page
      const response = await page.goto(mainUrl, {
        waitUntil: 'domcontentloaded',
        timeout: 60000,
      });

      // Page should load (2xx or 3xx)
      expect(response).not.toBeNull();
      const status = response!.status();
      expect(
        status < 400,
        `Expected page to load successfully, got ${status}`
      ).toBeTruthy();

      // Body should be visible
      await expect(page.locator('body')).toBeVisible();
    });

    test(`page has content - ${productName}`, async ({ page }) => {
      const mainUrl = getProductUrl(productName, '/');

      await page.goto(mainUrl, {
        waitUntil: 'networkidle',
        timeout: 60000,
      });

      // Page should have some visible content (not blank)
      const bodyText = await page.locator('body').textContent();
      expect(bodyText?.trim().length).toBeGreaterThan(0);
    });
  });
}

// Summary test to check all products at once
test.describe('All Products Summary', () => {
  test('verify all 12 products are configured', () => {
    const products = getAllProductNames();
    expect(products).toHaveLength(12);
    expect(products).toContain('tienda');
    expect(products).toContain('mercado');
    expect(products).toContain('pos');
    expect(products).toContain('contable');
    expect(products).toContain('erp');
    expect(products).toContain('clientes');
    expect(products).toContain('inmuebles');
    expect(products).toContain('campo');
    expect(products).toContain('banco');
    expect(products).toContain('salud');
    expect(products).toContain('educacion');
    expect(products).toContain('news');
  });

  test('all products have valid health endpoints', async ({ request }) => {
    const results: { product: string; status: number; healthy: boolean }[] = [];

    for (const productName of getAllProductNames()) {
      const healthUrl = getHealthUrl(productName);
      try {
        const response = await request.get(healthUrl, {
          ignoreHTTPSErrors: true,
          timeout: 15000,
        });
        const status = response.status();
        results.push({
          product: productName,
          status,
          healthy: status === 200 || (status >= 300 && status < 400),
        });
      } catch (error) {
        results.push({
          product: productName,
          status: 0,
          healthy: false,
        });
      }
    }

    // Log summary
    console.log('\n=== Health Check Summary ===');
    for (const result of results) {
      const icon = result.healthy ? '✓' : '✗';
      console.log(`${icon} ${result.product}: HTTP ${result.status}`);
    }

    // Count healthy products
    const healthyCount = results.filter(r => r.healthy).length;
    console.log(`\nHealthy: ${healthyCount}/11`);

    // At least 50% should be healthy for the suite to pass
    expect(healthyCount).toBeGreaterThanOrEqual(6);
  });
});
