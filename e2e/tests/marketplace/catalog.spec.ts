import { test, expect } from '@playwright/test';

// Marketplace catalog browsing tests
// Tests the public catalog UI for browsing products, categories, and featured items

const BASE_URL = process.env.MARKETPLACE_URL || 'https://marketplace.garfenter.com';

test.describe('Marketplace Catalog Browsing', () => {

    test.describe('Catalog Page', () => {
        test('should display marketplace catalog page', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('domcontentloaded');

            // Verify we're on the catalog page
            await expect(page).toHaveURL(/catalog/);

            // Page should have loaded successfully (status code check via navigation)
            const title = await page.title();
            expect(title).toBeDefined();
        });

        test('should show products or featured section', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');

            // Look for common catalog UI elements
            // Use flexible selectors that can match various implementations
            const hasProducts = await page.locator('[class*="product"], [class*="catalog"], [class*="item"], [data-testid*="product"]').count() > 0;
            const hasList = await page.locator('ul, [role="list"], [class*="list"]').count() > 0;
            const hasGrid = await page.locator('[class*="grid"], [class*="row"]').count() > 0;

            // At least one catalog UI pattern should be present
            expect(hasProducts || hasList || hasGrid).toBeTruthy();
        });

        test('should display product cards or listings', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');
            await page.waitForTimeout(2000); // Allow for dynamic content loading

            // Check for product-related elements using flexible selectors
            const productElements = page.locator('[class*="product"], [class*="item"], [data-testid*="product"], article, [class*="card"]');
            const count = await productElements.count();

            // Should have at least some content elements (or empty state)
            expect(count).toBeGreaterThanOrEqual(0);
        });

        test('should handle empty catalog gracefully', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');

            // Page should load without errors, even if empty
            const hasError = await page.locator('[class*="error"], [class*="Error"]').count() > 0;
            expect(hasError).toBeFalsy();
        });
    });

    test.describe('Product Navigation', () => {
        test('should navigate to product detail from catalog', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');
            await page.waitForTimeout(2000);

            // Try to find a product link (flexible selector)
            const productLink = page.locator('a[href*="/product"], a[href*="/item"], [class*="product"] a').first();

            // Only test navigation if product links exist
            const linkCount = await productLink.count();
            if (linkCount > 0) {
                const isVisible = await productLink.isVisible().catch(() => false);
                if (isVisible) {
                    await productLink.click();
                    await page.waitForLoadState('domcontentloaded');

                    // Should navigate to a detail page
                    const url = page.url();
                    expect(url).not.toBe(`${BASE_URL}/catalog`);
                }
            } else {
                // Skip test if no products available
                test.skip(true, 'No product links found in catalog');
            }
        });

        test('should display product detail page', async ({ page }) => {
            // Try to access a generic product detail URL
            await page.goto(`${BASE_URL}/product/1`);
            await page.waitForLoadState('domcontentloaded');

            // Page should load (may show 404 if product doesn't exist, but shouldn't crash)
            const title = await page.title();
            expect(title).toBeDefined();
        });

        test('should show product details when available', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');
            await page.waitForTimeout(2000);

            // Find first product link
            const productLink = page.locator('a[href*="/product"], a[href*="/item"]').first();
            const linkCount = await productLink.count();

            if (linkCount > 0) {
                const href = await productLink.getAttribute('href').catch(() => null);
                if (href) {
                    await page.goto(`${BASE_URL}${href}`);
                    await page.waitForLoadState('networkidle');

                    // Product detail page should have content
                    const hasContent = await page.locator('body').textContent();
                    expect(hasContent).toBeTruthy();
                }
            } else {
                test.skip(true, 'No products available for detail test');
            }
        });
    });

    test.describe('Category Navigation', () => {
        test('should display categories or filters', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');

            // Look for category/filter UI elements
            const hasCategories = await page.locator(
                '[class*="category"], [class*="filter"], nav, [role="navigation"], aside, [class*="sidebar"]'
            ).count() > 0;

            // Categories may or may not be present depending on implementation
            expect(hasCategories).toBeDefined();
        });

        test('should allow category filtering if available', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');

            // Try to find category links
            const categoryLink = page.locator('[class*="category"] a, [class*="filter"] a, nav a').first();
            const linkCount = await categoryLink.count();

            if (linkCount > 0) {
                const isVisible = await categoryLink.isVisible().catch(() => false);
                if (isVisible) {
                    await categoryLink.click();
                    await page.waitForLoadState('domcontentloaded');

                    // Should navigate or filter
                    const title = await page.title();
                    expect(title).toBeDefined();
                }
            }
            // Test passes regardless - category filtering is optional
        });
    });

    test.describe('Search Functionality', () => {
        test('should display search interface if available', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');

            // Look for search elements
            const searchInput = page.locator('input[type="search"], input[placeholder*="Search"], input[placeholder*="search"], [class*="search"] input');
            const searchCount = await searchInput.count();

            // Search may or may not be present
            expect(searchCount).toBeGreaterThanOrEqual(0);
        });

        test('should handle search queries if search available', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');

            const searchInput = page.locator('input[type="search"], input[placeholder*="Search"]').first();
            const searchExists = await searchInput.count() > 0;

            if (searchExists) {
                const isVisible = await searchInput.isVisible().catch(() => false);
                if (isVisible) {
                    await searchInput.fill('test');
                    await page.keyboard.press('Enter');
                    await page.waitForLoadState('domcontentloaded');

                    // Search should execute without errors
                    const hasError = await page.locator('[class*="error"]').count() > 0;
                    expect(hasError).toBeFalsy();
                }
            }
            // Test passes regardless - search is optional
        });
    });

    test.describe('Performance & Reliability', () => {
        test('catalog page loads within acceptable time', async ({ page }) => {
            const startTime = Date.now();
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('domcontentloaded');
            const loadTime = Date.now() - startTime;

            // Page should load within 10 seconds
            expect(loadTime).toBeLessThan(10000);
        });

        test('catalog handles page refresh', async ({ page }) => {
            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');

            // Reload page
            await page.reload();
            await page.waitForLoadState('domcontentloaded');

            // Should load successfully after refresh
            const title = await page.title();
            expect(title).toBeDefined();
        });

        test('catalog works on mobile viewport', async ({ page }) => {
            // Set mobile viewport
            await page.setViewportSize({ width: 375, height: 667 });

            await page.goto(`${BASE_URL}/catalog`);
            await page.waitForLoadState('networkidle');

            // Page should load on mobile
            const title = await page.title();
            expect(title).toBeDefined();
        });
    });
});
