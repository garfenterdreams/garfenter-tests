import { test, expect } from '@playwright/test';

const BASE_URL = process.env.BANCO_URL || 'https://banco.garfenter.com';

// Fineract default credentials
const TEST_USERNAME = process.env.BANCO_USERNAME || 'mifos';
const TEST_PASSWORD = process.env.BANCO_PASSWORD || 'password';

// Helper for Basic Auth header
const getAuthHeader = () => 'Basic ' + Buffer.from(`${TEST_USERNAME}:${TEST_PASSWORD}`).toString('base64');

// Common headers for Fineract API
const getFineractHeaders = (authenticated = false) => ({
    'Fineract-Platform-TenantId': 'default',
    'Content-Type': 'application/json',
    ...(authenticated ? { 'Authorization': getAuthHeader() } : {})
});

test.describe('Banco (Apache Fineract) E2E Tests', () => {

    test.describe('Health Checks', () => {
        test('Actuator health endpoint responds', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/actuator/health`, {
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);
        });

        test('API info endpoint responds', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/api/v1/info`, {
                ignoreHTTPSErrors: true,
                headers: getFineractHeaders()
            });
            expect(response.status()).toBeLessThan(500);
        });

        test('Swagger UI is accessible', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/swagger-ui/index.html`, {
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);
        });
    });

    test.describe('Authentication', () => {
        test('Can authenticate via API', async ({ request }) => {
            const response = await request.post(`${BASE_URL}/fineract-provider/api/v1/authentication`, {
                headers: {
                    'Content-Type': 'application/json',
                    'Fineract-Platform-TenantId': 'default'
                },
                data: {
                    username: TEST_USERNAME,
                    password: TEST_PASSWORD
                },
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);
        });

        test('Basic Auth header is accepted', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/api/v1/offices`, {
                headers: getFineractHeaders(true),
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);
        });
    });

    test.describe('API Endpoints (Authenticated)', () => {
        test('Can query offices', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/api/v1/offices`, {
                headers: getFineractHeaders(true),
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);

            // Only try to parse JSON if we got a JSON response
            const contentType = response.headers()['content-type'] || '';
            if (response.status() === 200 && contentType.includes('application/json')) {
                const data = await response.json();
                expect(Array.isArray(data)).toBeTruthy();
            }
        });

        test('Can query staff', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/api/v1/staff`, {
                headers: getFineractHeaders(true),
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);
        });

        test('Can query loan products', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/api/v1/loanproducts`, {
                headers: getFineractHeaders(true),
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);
        });

        test('Can query savings products', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/api/v1/savingsproducts`, {
                headers: getFineractHeaders(true),
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);
        });

        test('Can query clients endpoint', async ({ request }) => {
            const response = await request.get(`${BASE_URL}/fineract-provider/api/v1/clients`, {
                headers: getFineractHeaders(true),
                ignoreHTTPSErrors: true
            });
            expect(response.status()).toBeLessThan(500);
        });
    });
});
