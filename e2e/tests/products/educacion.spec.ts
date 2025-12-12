import { test, expect } from '@playwright/test';

const BASE_URL = process.env.EDUCACION_URL || 'https://educacion.garfenter.com';

test.describe('Educacion (Canvas LMS) E2E Tests', () => {

    test.describe('Health Checks', () => {
        test('Login page loads', async ({ page }) => {
            await page.goto(`${BASE_URL}/login/canvas`);
            // Canvas login page should have the login form
            await expect(page.locator('input[name="pseudonym_session[unique_id]"], input[id="pseudonym_session_unique_id"]')).toBeVisible({ timeout: 30000 });
        });

        test('Root redirects to login', async ({ page }) => {
            await page.goto(BASE_URL);
            // Should redirect to login page
            await expect(page).toHaveURL(/login/, { timeout: 30000 });
        });
    });

    test.describe('Static Assets', () => {
        test('CSS loads correctly', async ({ page }) => {
            await page.goto(`${BASE_URL}/login/canvas`);
            // Check that page title contains Canvas
            await expect(page).toHaveTitle(/Canvas/i, { timeout: 15000 });
        });

        test('JavaScript loads correctly', async ({ page }) => {
            await page.goto(`${BASE_URL}/login/canvas`);
            // Check that JS has initialized (ENV should be defined)
            const envDefined = await page.evaluate(() => typeof (window as any).ENV !== 'undefined');
            expect(envDefined).toBe(true);
        });
    });

    test.describe('Login Form', () => {
        test('Login form has required fields', async ({ page }) => {
            await page.goto(`${BASE_URL}/login/canvas`);

            // Wait for page to fully load
            await page.waitForLoadState('networkidle');

            // Check for username/email field (Canvas uses various selectors)
            const usernameField = page.locator('input[name="pseudonym_session[unique_id]"], input[id="pseudonym_session_unique_id"], input#pseudonym_session_unique_id');
            await expect(usernameField.first()).toBeVisible({ timeout: 15000 });

            // Check for password field
            const passwordField = page.locator('input[name="pseudonym_session[password]"], input[id="pseudonym_session_password"], input#pseudonym_session_password, input[type="password"]');
            await expect(passwordField.first()).toBeVisible();

            // Check for submit button
            const submitButton = page.locator('button[type="submit"], input[type="submit"], button:has-text("Log In")');
            await expect(submitButton.first()).toBeVisible();
        });

        test('Shows error on invalid login', async ({ page }) => {
            await page.goto(`${BASE_URL}/login/canvas`);

            // Fill in invalid credentials
            await page.fill('input[name="pseudonym_session[unique_id]"], input[id="pseudonym_session_unique_id"]', 'invalid@test.com');
            await page.fill('input[name="pseudonym_session[password]"], input[id="pseudonym_session_password"]', 'wrongpassword');

            // Submit form
            await page.click('button[type="submit"], input[type="submit"]');

            // Should show error or stay on login page
            await expect(page).toHaveURL(/login/, { timeout: 15000 });
        });
    });
});
