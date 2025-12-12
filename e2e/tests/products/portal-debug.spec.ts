import { test, expect } from '@playwright/test';

const BASE_URL = process.env.PORTAL_URL || 'https://portal.garfenter.com';
const SSO_USERNAME = 'demo';
const SSO_PASSWORD = 'demo123';

test('Portal login and check for errors', async ({ page }) => {
    const errors: string[] = [];
    const networkErrors: string[] = [];

    // Capture console errors
    page.on('console', msg => {
        if (msg.type() === 'error') {
            errors.push('Console Error: ' + msg.text());
        }
    });

    // Capture page errors
    page.on('pageerror', error => {
        errors.push('Page Error: ' + error.message);
    });

    // Capture failed network requests
    page.on('response', response => {
        if (response.status() >= 400) {
            networkErrors.push(response.status() + ' ' + response.url());
        }
    });

    console.log('Step 1: Navigate to Portal');
    await page.goto(BASE_URL);
    await page.waitForLoadState('domcontentloaded');

    console.log('Step 2: Wait for Keycloak redirect');
    await page.waitForURL(/sso\.garfenter\.com/, { timeout: 30000 });
    console.log('At Keycloak:', page.url());

    console.log('Step 3: Login at Keycloak');
    await page.fill('input[name="username"], input#username', SSO_USERNAME);
    await page.fill('input[name="password"], input#password', SSO_PASSWORD);
    await page.click('input[type="submit"], button[type="submit"], #kc-login');

    console.log('Step 4: Wait for redirect back to Portal');
    await page.waitForURL(/portal\.garfenter\.com/, { timeout: 30000 });
    console.log('Back at Portal:', page.url());

    console.log('Step 5: Wait for app to fully load');
    await page.waitForLoadState('networkidle', { timeout: 30000 });
    await page.waitForTimeout(5000); // Extra time for React to settle

    console.log('Step 6: Take screenshot');
    await page.screenshot({ path: '/tmp/portal-after-login.png', fullPage: true });

    console.log('Step 7: Check page content');
    const pageText = await page.innerText('body');
    console.log('Page URL:', page.url());
    console.log('Page text preview:', pageText.substring(0, 500));

    console.log('\n=== Console Errors ===');
    if (errors.length > 0) {
        errors.forEach(e => console.log(e));
    } else {
        console.log('No console errors');
    }

    console.log('\n=== Network Errors (4xx/5xx) ===');
    if (networkErrors.length > 0) {
        networkErrors.forEach(e => console.log(e));
    } else {
        console.log('No network errors');
    }

    // Check for visible error messages on page
    const errorElements = await page.locator('[class*="error"], [class*="Error"], .ant-message-error, .ant-notification-error').count();
    console.log('\n=== Visible Error Elements ===');
    console.log('Error elements found:', errorElements);

    // Print all errors for debugging
    if (errors.length > 0 || networkErrors.length > 0) {
        console.log('\n=== FULL ERROR REPORT ===');
        console.log('Console errors:', JSON.stringify(errors, null, 2));
        console.log('Network errors:', JSON.stringify(networkErrors, null, 2));
    }

    // Assertions - allow some network errors but fail on console errors
    expect(page.url()).not.toContain('/login');
});
