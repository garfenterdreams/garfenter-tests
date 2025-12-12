import { defineConfig, devices } from '@playwright/test';
import { config } from 'dotenv';
import * as path from 'path';

// Load environment variables
config({ path: path.resolve(__dirname, '.env') });

const baseURL = process.env.BASE_URL || 'https://garfenter.com';
const isCI = !!process.env.CI;

export default defineConfig({
  testDir: './tests',
  outputDir: 'results/traces',

  // Parallel execution
  fullyParallel: true,
  forbidOnly: isCI,
  retries: isCI ? 2 : 1,
  workers: isCI ? 2 : 4,

  // Timeouts
  timeout: 60 * 1000, // 60 seconds per test
  expect: {
    timeout: 10000,
    toHaveScreenshot: {
      maxDiffPixels: 100,
      threshold: 0.2,
    },
  },

  // Global settings
  use: {
    baseURL,
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
    headless: process.env.HEADLESS !== 'false',
    ignoreHTTPSErrors: true, // For self-signed certs (banco)
    testIdAttribute: 'data-testid',
    actionTimeout: 15000,
    navigationTimeout: 30000,
    locale: 'es-GT',
    timezoneId: 'America/Guatemala',
  },

  // Reporters
  reporter: [
    ['list'],
    ['html', { outputFolder: 'results/reports', open: 'never' }],
    ['json', { outputFile: 'results/reports/results.json' }],
    ['junit', { outputFile: 'results/reports/junit.xml' }],
  ],

  // Test projects (browsers)
  projects: [
    // Chrome tests
    {
      name: 'chromium',
      use: {
        ...devices['Desktop Chrome'],
        permissions: ['clipboard-read', 'clipboard-write'],
      },
    },
    // Firefox tests
    {
      name: 'firefox',
      use: {
        ...devices['Desktop Firefox'],
      },
    },
    // Mobile Chrome
    {
      name: 'mobile-chrome',
      use: {
        ...devices['Pixel 5'],
      },
    },
  ],

  // Web server (optional - for local testing)
  // webServer: {
  //   command: 'docker compose up',
  //   url: 'http://localhost',
  //   reuseExistingServer: !isCI,
  // },
});
