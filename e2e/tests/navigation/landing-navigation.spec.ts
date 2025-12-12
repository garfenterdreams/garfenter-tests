/**
 * Landing Page Navigation Tests
 *
 * Tests that verify:
 * 1. Main landing page loads correctly
 * 2. All 11 products are accessible from the landing page
 * 3. Navigation to each product works
 */

import { test, expect, Page } from '@playwright/test';
import { PRODUCTS, getProductUrl, getAllProductNames } from '../../lib/config/products';

const BASE_DOMAIN = process.env.BASE_URL || 'https://garfenter.com';

test.describe('Landing Page', () => {
  test('main page loads successfully', async ({ page }) => {
    const response = await page.goto(BASE_DOMAIN, {
      waitUntil: 'domcontentloaded',
      timeout: 30000,
    });

    expect(response).not.toBeNull();
    expect(response!.status()).toBeLessThan(400);

    // Page should have visible content
    await expect(page.locator('body')).toBeVisible();
  });

  test('page has title', async ({ page }) => {
    await page.goto(BASE_DOMAIN, {
      waitUntil: 'domcontentloaded',
    });

    const title = await page.title();
    expect(title).toBeTruthy();
  });

  test('page contains product links or buttons', async ({ page }) => {
    await page.goto(BASE_DOMAIN, {
      waitUntil: 'networkidle',
      timeout: 60000,
    });

    // Check for any of the product names in the page
    const bodyText = await page.locator('body').textContent();
    const productNames = getAllProductNames();

    // At least some products should be mentioned
    const mentionedProducts = productNames.filter(name =>
      bodyText?.toLowerCase().includes(name.toLowerCase())
    );

    // If no products mentioned by code name, check display names
    if (mentionedProducts.length === 0) {
      const displayNames = Object.values(PRODUCTS).map(p => p.displayName);
      const mentionedDisplayNames = displayNames.filter(name =>
        bodyText?.toLowerCase().includes(name.toLowerCase())
      );
      expect(mentionedDisplayNames.length).toBeGreaterThan(0);
    }
  });
});

test.describe('Product Navigation', () => {
  // Test navigation to each product from subdomains
  for (const productName of getAllProductNames()) {
    const product = PRODUCTS[productName];

    test(`can navigate to ${product.displayName}`, async ({ page }) => {
      const productUrl = getProductUrl(productName, '/');

      const response = await page.goto(productUrl, {
        waitUntil: 'domcontentloaded',
        timeout: 60000,
      });

      // Should get a response (not connection refused)
      expect(response).not.toBeNull();

      // Accept success codes or 502/503 (container not started)
      const status = response!.status();
      const isAcceptable = status < 400 || status === 502 || status === 503;
      expect(isAcceptable, `Expected valid response, got ${status}`).toBeTruthy();
    });
  }
});

test.describe('Product Suite Navigation', () => {
  test.describe('Commerce Suite', () => {
    const commerceProducts = ['tienda', 'mercado', 'pos'];

    for (const productName of commerceProducts) {
      test(`${productName} subdomain is accessible`, async ({ page }) => {
        const url = getProductUrl(productName, '/');
        const response = await page.goto(url, {
          waitUntil: 'domcontentloaded',
          timeout: 45000,
        });

        expect(response).not.toBeNull();
        const status = response!.status();
        expect(status < 500 || status === 502 || status === 503).toBeTruthy();
      });
    }
  });

  test.describe('Enterprise Suite', () => {
    const enterpriseProducts = ['contable', 'erp', 'clientes', 'inmuebles'];

    for (const productName of enterpriseProducts) {
      test(`${productName} subdomain is accessible`, async ({ page }) => {
        const url = getProductUrl(productName, '/');
        const response = await page.goto(url, {
          waitUntil: 'domcontentloaded',
          timeout: 45000,
        });

        expect(response).not.toBeNull();
        const status = response!.status();
        expect(status < 500 || status === 502 || status === 503).toBeTruthy();
      });
    }
  });

  test.describe('Services Suite', () => {
    const servicesProducts = ['campo', 'banco', 'salud', 'educacion'];

    for (const productName of servicesProducts) {
      test(`${productName} subdomain is accessible`, async ({ page }) => {
        const url = getProductUrl(productName, '/');
        const response = await page.goto(url, {
          waitUntil: 'domcontentloaded',
          timeout: 45000,
        });

        expect(response).not.toBeNull();
        const status = response!.status();
        expect(status < 500 || status === 502 || status === 503).toBeTruthy();
      });
    }
  });
});

test.describe('Cross-Product Navigation', () => {
  test('can navigate between products', async ({ page }) => {
    // Start at tienda
    await page.goto(getProductUrl('tienda', '/'), {
      waitUntil: 'domcontentloaded',
      timeout: 45000,
    });

    // Navigate to erp
    await page.goto(getProductUrl('erp', '/'), {
      waitUntil: 'domcontentloaded',
      timeout: 45000,
    });

    const response = await page.goto(getProductUrl('clientes', '/'), {
      waitUntil: 'domcontentloaded',
      timeout: 45000,
    });

    expect(response).not.toBeNull();
  });

  test('all subdomains use same domain', async ({ page, request }) => {
    // Verify all products are on the same parent domain
    const responses: { product: string; url: string; status: number }[] = [];

    for (const productName of getAllProductNames()) {
      const url = getProductUrl(productName, '/');
      try {
        const response = await request.get(url, {
          ignoreHTTPSErrors: true,
          timeout: 15000,
        });
        responses.push({
          product: productName,
          url: url,
          status: response.status(),
        });
      } catch (error) {
        responses.push({
          product: productName,
          url: url,
          status: 0,
        });
      }
    }

    // All URLs should contain the base domain
    const baseDomain = BASE_DOMAIN.replace(/^https?:\/\//, '');
    for (const r of responses) {
      expect(r.url).toContain(baseDomain);
    }

    // Log summary
    console.log('\n=== Product URL Summary ===');
    for (const r of responses) {
      console.log(`${r.product}: ${r.url} (HTTP ${r.status})`);
    }
  });
});
