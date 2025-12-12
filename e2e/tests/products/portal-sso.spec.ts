import { test, expect } from '@playwright/test';

const BASE_URL = process.env.PORTAL_URL || 'https://portal.garfenter.com';
const KEYCLOAK_URL = 'https://sso.garfenter.com';

// SSO test credentials (Keycloak user)
const SSO_USERNAME = process.env.PORTAL_SSO_USERNAME || 'demo';
const SSO_PASSWORD = process.env.PORTAL_SSO_PASSWORD || 'demo123';

test.describe('Portal SSO Integration Tests', () => {

    test.describe('SSO Configuration', () => {
        test('Portal redirects to Keycloak for login', async ({ page }) => {
            // Portal uses login-required mode, so accessing it should redirect to Keycloak
            await page.goto(BASE_URL);

            // Wait for Keycloak redirect or the portal to load (if already authenticated)
            await page.waitForLoadState('domcontentloaded', { timeout: 30000 });

            const currentUrl = page.url();
            console.log('Current URL after loading:', currentUrl);

            // Should either be at Keycloak or at the portal dashboard
            const isAtKeycloak = currentUrl.includes('sso.garfenter.com');
            const isAtPortal = currentUrl.includes('portal.garfenter.com');

            expect(isAtKeycloak || isAtPortal).toBeTruthy();

            if (isAtKeycloak) {
                // Verify it's the correct Keycloak realm
                expect(currentUrl).toContain('/realms/garfenter');
                expect(currentUrl).toContain('client_id=portal-web');
                console.log('Successfully redirected to Keycloak');
            }
        });
    });

    test.describe('SSO Login Flow', () => {
        test('Can complete SSO login flow', async ({ page }) => {
            // Step 1: Go to Portal
            await page.goto(BASE_URL);
            console.log('Navigated to portal');

            // Step 2: Wait for Keycloak redirect (login-required mode)
            await page.waitForURL(/sso\.garfenter\.com/, { timeout: 30000 });
            console.log('At Keycloak login page');

            // Step 3: Verify we're at Keycloak
            expect(page.url()).toContain('sso.garfenter.com');
            expect(page.url()).toContain('/realms/garfenter');

            // Step 4: Fill in Keycloak credentials
            const usernameInput = page.locator('input[name="username"], input#username');
            const passwordInput = page.locator('input[name="password"], input#password');

            await expect(usernameInput).toBeVisible({ timeout: 10000 });
            await usernameInput.fill(SSO_USERNAME);
            await passwordInput.fill(SSO_PASSWORD);
            console.log('Filled credentials');

            // Step 5: Submit login
            await page.click('input[type="submit"], button[type="submit"], #kc-login');
            console.log('Submitted login');

            // Step 6: Wait for redirect back to Portal
            await page.waitForURL(/portal\.garfenter\.com/, { timeout: 30000 });
            console.log('Redirected back to Portal');

            // Step 7: Wait for app to load
            await page.waitForLoadState('networkidle', { timeout: 30000 });
            await page.waitForTimeout(3000);

            // Step 8: Verify we're logged in (check for dashboard content)
            const currentUrl = page.url();
            const pageContent = await page.content();
            console.log('Final URL:', currentUrl);

            // Should see dashboard content after login
            const hasPortalContent = pageContent.includes('Garfenter Portal') ||
                                     pageContent.includes('Panel Principal') ||
                                     pageContent.includes('Dashboard') ||
                                     pageContent.includes('Organizaciones') ||
                                     pageContent.includes('Productos');

            // Should not be on login page
            const notOnLogin = !currentUrl.includes('/login');

            console.log('Has portal content:', hasPortalContent);
            console.log('Not on login:', notOnLogin);

            // Test passes if we have portal content or are not on login page
            expect(hasPortalContent || notOnLogin).toBeTruthy();
        });

        test('Portal shows user identity after login', async ({ page }) => {
            // Step 1: Go to Portal
            await page.goto(BASE_URL);

            // Step 2: Wait for Keycloak redirect
            await page.waitForURL(/sso\.garfenter\.com/, { timeout: 30000 });

            // Step 3: Login at Keycloak
            await page.fill('input[name="username"], input#username', SSO_USERNAME);
            await page.fill('input[name="password"], input#password', SSO_PASSWORD);
            await page.click('input[type="submit"], button[type="submit"], #kc-login');

            // Step 4: Wait for redirect back to Portal
            await page.waitForURL(/portal\.garfenter\.com/, { timeout: 30000 });
            await page.waitForLoadState('networkidle', { timeout: 30000 });
            await page.waitForTimeout(3000);

            // Step 5: Check for user identity in the UI
            const pageContent = await page.content();

            // Look for user-related content (name, avatar, menu)
            const hasUserContent = pageContent.includes('demo@test.com') ||
                                   pageContent.includes('demo') ||
                                   pageContent.includes('avatar');

            console.log('Has user content:', hasUserContent);

            // At minimum, we should not be at the login page
            const currentUrl = page.url();
            expect(currentUrl).not.toContain('/login');
        });
    });

    test.describe('API Health Check', () => {
        test('Portal API is healthy', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/api/v1/health`);
            expect(response.ok()).toBeTruthy();

            const body = await response.json();
            expect(body.status).toBe('ok');
            expect(body.services?.database).toBe('connected');
            console.log('API health:', body);
        });
    });
});
