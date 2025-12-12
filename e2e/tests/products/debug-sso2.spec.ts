import { test, expect } from '@playwright/test';

const BASE_URL = process.env.TIENDA_URL || 'https://tienda.garfenter.com';
const DASHBOARD_URL = `${BASE_URL}/dashboard/`;
const SSO_EMAIL = 'demo@garfenter.com';
const SSO_PASSWORD = 'GarfenterDemo2024!';

test('Debug SSO flow with error capture', async ({ page }) => {
    const graphqlResponses: any[] = [];
    
    page.on('response', async res => {
        if (res.url().includes('graphql')) {
            try {
                const body = await res.json();
                const opName = Object.keys(body.data || {})[0] || 'unknown';
                graphqlResponses.push({ op: opName, body });
                if (body.errors) {
                    console.log('GraphQL Error:', JSON.stringify(body.errors, null, 2));
                }
                if (body.data?.externalObtainAccessTokens) {
                    console.log('externalObtainAccessTokens response:', JSON.stringify(body.data.externalObtainAccessTokens, null, 2));
                }
            } catch(e) {}
        }
    });

    await page.goto(DASHBOARD_URL);
    await page.waitForURL(/sso\.garfenter\.com/, { timeout: 30000 });
    await page.fill('input[name="username"]', SSO_EMAIL);
    await page.fill('input[name="password"]', SSO_PASSWORD);
    await page.click('input[type="submit"]');
    await page.waitForURL(/tienda\.garfenter\.com/, { timeout: 30000 });
    
    // Wait for GraphQL calls to complete
    await page.waitForTimeout(5000);
    
    console.log('Total GraphQL responses:', graphqlResponses.length);
});
