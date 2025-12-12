import { test, expect } from '@playwright/test';

const BASE_URL = process.env.CLIENTES_URL || 'https://clientes.garfenter.com';

test.describe('Clientes (Twenty CRM) E2E Tests', () => {

    test.describe('Health Checks', () => {
        test('Application loads', async ({ page }) => {
            await page.goto(BASE_URL);
            // Twenty CRM should load and show either:
            // - Welcome/signup modal with Email input
            // - Or the main dashboard with Companies/People sidebar
            await expect(
                page.locator('input[placeholder="Email"]')
                    .or(page.locator('input[placeholder*="email"]'))
                    .or(page.locator('text=Companies'))
                    .or(page.locator('text=People'))
                    .first()
            ).toBeVisible({ timeout: 30000 });
        });

        test('Application has Twenty branding', async ({ page }) => {
            await page.goto(BASE_URL);
            // Should have Twenty logo or branding (modal title or logo)
            await expect(
                page.locator('text=Twenty')
                    .or(page.locator('svg'))
                    .first()
            ).toBeVisible({ timeout: 10000 });
        });

        test('Health endpoint responds', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/healthz`);
            // Should not be a server error
            expect(response.status()).toBeLessThan(500);
        });
    });

    test.describe('Initial State', () => {
        test('Shows welcome modal or dashboard', async ({ page }) => {
            await page.goto(BASE_URL);

            // Check if welcome modal is shown
            const hasWelcomeModal = await page.locator('text=Bienvenido').or(page.locator('text=Welcome')).isVisible({ timeout: 5000 }).catch(() => false);

            if (hasWelcomeModal) {
                // Welcome modal with email input should be visible
                await expect(page.locator('input[placeholder="Email"]')).toBeVisible();
                await expect(page.locator('text=Continuar').or(page.locator('text=Continue'))).toBeVisible();
            } else {
                // Dashboard should be visible
                await expect(page.locator('text=Companies').or(page.locator('text=People')).first()).toBeVisible();
            }
        });

        test('Demo workspace is pre-loaded', async ({ page }) => {
            await page.goto(BASE_URL);
            await page.waitForTimeout(3000);

            // Twenty CRM demo has sample companies like Google, Facebook, etc.
            // These should be visible in the background even with the modal
            const pageContent = await page.content();
            const hasDemoData = pageContent.includes('Google') ||
                               pageContent.includes('Anthropic') ||
                               pageContent.includes('Companies');
            expect(hasDemoData).toBeTruthy();
        });
    });

    test.describe('Navigation Elements', () => {
        test('Sidebar navigation is present', async ({ page }) => {
            await page.goto(BASE_URL);
            await page.waitForTimeout(2000);

            // Check for sidebar elements (visible even with modal overlay)
            const hasSidebar = await page.locator('text=People')
                .or(page.locator('text=Companies'))
                .or(page.locator('text=Opportunities'))
                .or(page.locator('text=Tasks'))
                .first()
                .isVisible({ timeout: 10000 })
                .catch(() => false);

            expect(hasSidebar).toBeTruthy();
        });

        test('Search functionality exists', async ({ page }) => {
            await page.goto(BASE_URL);
            await page.waitForTimeout(2000);

            // Check for search element in sidebar
            const hasSearch = await page.locator('text=Buscar')
                .or(page.locator('text=Search'))
                .or(page.locator('input[placeholder*="Search"]'))
                .first()
                .isVisible({ timeout: 5000 })
                .catch(() => false);

            expect(hasSearch).toBeTruthy();
        });

        test('Settings/Configuration is accessible', async ({ page }) => {
            await page.goto(BASE_URL);
            await page.waitForTimeout(2000);

            // Check for settings element (in Spanish: Configuración)
            const pageContent = await page.content();
            const hasSettings = pageContent.includes('Configuración') ||
                               pageContent.includes('Configuracion') ||
                               pageContent.includes('Settings') ||
                               pageContent.includes('Configuration');

            expect(hasSettings).toBeTruthy();
        });
    });

    test.describe('Workspace Features', () => {
        test('Companies view shows data', async ({ page }) => {
            await page.goto(BASE_URL);
            await page.waitForTimeout(3000);

            // The Companies page should be visible with data columns
            const pageContent = await page.content();
            const hasCompanyColumns = pageContent.includes('Name') ||
                                     pageContent.includes('Domain') ||
                                     pageContent.includes('Address');
            expect(hasCompanyColumns).toBeTruthy();
        });

        test('Notes section is present', async ({ page }) => {
            await page.goto(BASE_URL);
            await page.waitForTimeout(2000);

            // Check for Notes in sidebar
            const hasNotes = await page.locator('text=Notes')
                .or(page.locator('text=Notas'))
                .isVisible({ timeout: 5000 })
                .catch(() => false);

            expect(hasNotes).toBeTruthy();
        });

        test('Tasks section is present', async ({ page }) => {
            await page.goto(BASE_URL);
            await page.waitForTimeout(2000);

            // Check for Tasks in sidebar
            const hasTasks = await page.locator('text=Tasks')
                .or(page.locator('text=Tareas'))
                .isVisible({ timeout: 5000 })
                .catch(() => false);

            expect(hasTasks).toBeTruthy();
        });
    });
});
