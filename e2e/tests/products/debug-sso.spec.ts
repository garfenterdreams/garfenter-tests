import { test, expect } from '@playwright/test';

const BASE_URL = process.env.TIENDA_URL || 'https://tienda.garfenter.com';
const DASHBOARD_URL = `${BASE_URL}/dashboard/`;
const SSO_EMAIL = 'demo@garfenter.com';
const SSO_PASSWORD = 'GarfenterDemo2024!';

test('Debug SSO flow', async ({ page }) => {
    // Enable request/response logging
    page.on('request', req => {
        if (req.url().includes('graphql')) {
            console.log('>> GraphQL:', req.postData()?.substring(0, 100));
        }
    });
    page.on('response', async res => {
        if (res.url().includes('graphql')) {
            try {
                const body = await res.json();
                if (body.errors) console.log('<< GraphQL ERROR:', JSON.stringify(body.errors));
            } catch(e) {}
        }
    });

    console.log('Step 1: Going to dashboard');
    await page.goto(DASHBOARD_URL);
    
    console.log('Step 2: Waiting for redirect');
    await page.waitForURL(/sso\.garfenter\.com/, { timeout: 30000 });
    console.log('At Keycloak:', page.url().substring(0, 80));

    console.log('Step 3: Logging in');
    await page.fill('input[name="username"]', SSO_EMAIL);
    await page.fill('input[name="password"]', SSO_PASSWORD);
    await page.click('input[type="submit"]');

    console.log('Step 4: Waiting for callback');
    await page.waitForURL(/tienda\.garfenter\.com/, { timeout: 30000 });
    console.log('Returned to:', page.url().substring(0, 100));

    // Wait and observe
    for (let i = 0; i < 10; i++) {
        await page.waitForTimeout(1000);
        console.log(`After ${i+1}s:`, page.url().substring(0, 100));
    }

    // Check page content
    const content = await page.content();
    if (content.includes('permission')) console.log('Found: permission text');
    if (content.includes('error')) console.log('Found: error text');
    if (content.includes('Catalog')) console.log('Found: Catalog menu');
});
