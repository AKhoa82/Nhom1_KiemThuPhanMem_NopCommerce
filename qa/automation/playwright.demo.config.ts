import { defineConfig } from '@playwright/test';
import base from './playwright.config';

// T15 demo walkthrough: replays runbook steps 3-5 (Cart add/update/remove,
// coupons, guest checkout) and saves one screenshot per step. Kept out of
// ./tests so `test:all`, `test:list` and CI suites are unchanged.
const reportDir = process.env.QA_REPORT_DIR ?? './reports/demo-walkthrough';

export default defineConfig({
  ...base,
  testDir: './demo',
  outputDir: process.env.QA_ARTIFACT_DIR ?? './artifacts/demo-walkthrough',
  reporter: [
    ['list'],
    ['html', { outputFolder: `${reportDir}/html`, open: 'never' }],
    ['junit', { outputFile: `${reportDir}/junit.xml` }],
    ['./reporters/run-manifest-reporter.ts'],
  ],
  use: { ...base.use, viewport: { width: 1366, height: 900 } },
});
