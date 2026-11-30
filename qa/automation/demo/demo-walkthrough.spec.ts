import { mkdirSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { expect, test, type Page } from '@playwright/test';
import { loadPairwiseCases } from '../tests/helpers/pairwise-data';
import { resetFixture } from '../tests/helpers/fixtures';
import {
  applyCouponCode,
  beginCheckout,
  completeLocalCheckout,
  ensureUsdCurrency,
  invalidCoupon,
  removeCartLine,
  submitMissingRequiredBillingAddress,
  updateCartLine,
  validCoupon,
} from '../tests/helpers/cart-checkout';
import { runtimeConfig } from '../tests/helpers/runtime-config';

// Replays docs/demo-runbook.md steps 3-5 exactly as a presenter would click
// them, as a guest in USD. Run: npm run demo:walkthrough (after demo-env.ps1).
const shotDir = resolve(process.env.QA_DEMO_SHOT_DIR ?? join(process.env.QA_REPORT_DIR ?? 'reports/demo-walkthrough', 'screenshots'));
const simpleName = 'PW-Simple-Stock';
const shirtName = 'PW-Shirt-Variants';

async function shot(page: Page, name: string): Promise<void> {
  const path = join(shotDir, `${name}.png`);
  await page.screenshot({ path, fullPage: true });
  await test.info().attach(name, { path, contentType: 'image/png' });
}

const cartLines = (page: Page) => page.locator('table.cart tbody tr');
const lineFor = (page: Page, name: string) => cartLines(page).filter({ hasText: name });

test('DEMO-01 runbook steps 3-5: add, update, remove, coupon and guest checkout', async ({ page }) => {
  test.skip(!runtimeConfig.sqlPassword || !runtimeConfig.billing.email, 'FIXTURE_BLOCKED: run scripts/demo-env.ps1 first.');
  mkdirSync(shotDir, { recursive: true });

  // Same isolated guest fixture as PW-007: stock back to manifest values.
  const pw007 = loadPairwiseCases().find(row => row.caseId === 'PW-007');
  if (!pw007) throw new Error('PW-007 missing from generated-cases.csv');
  await resetFixture(page, pw007);

  // Step 3 - add products.
  await page.goto('/');
  await ensureUsdCurrency(page);
  await shot(page, '03-0-home-usd');

  await page.goto(runtimeConfig.simpleProductPath);
  await ensureUsdCurrency(page);
  await page.locator('input.qty-input').fill('2');
  await page.locator('button[id^="add-to-cart-button-"]').click();
  await expect(page.locator('.bar-notification.success')).toBeVisible();

  await page.goto(runtimeConfig.configurableProductPath);
  const attributes = page.locator('select[name^="product_attribute_"]');
  await attributes.nth(0).selectOption({ label: 'Red' });
  await attributes.nth(1).selectOption({ label: 'S' });
  await page.locator('input.qty-input').fill('1');
  await shot(page, '03-1-shirt-red-s');
  await page.locator('button[id^="add-to-cart-button-"]').click();
  await expect(page.locator('.bar-notification.success')).toBeVisible();

  await page.goto('/cart');
  await expect(cartLines(page)).toHaveCount(2);
  await expect(page.locator('.cart-total .order-subtotal .value-summary')).toContainText('$400.00');
  await shot(page, '03-2-cart-two-lines-400');

  // Step 4.1 - update over stock: warning names limit 5, quantity stays 1.
  await updateCartLine(page, shirtName, 6);
  await expect(lineFor(page, shirtName).locator('.message-error, .warnings')).toContainText(/\b5\b/);
  await expect(lineFor(page, shirtName).locator('input.qty-input')).toHaveValue('1');
  await shot(page, '04-1-update-6-rejected');

  // Step 4.2 - update exactly to the limit.
  await updateCartLine(page, shirtName, 5);
  await expect(lineFor(page, shirtName).locator('input.qty-input')).toHaveValue('5');
  await expect(lineFor(page, shirtName).locator('.message-error, .warnings')).toHaveCount(0);
  await shot(page, '04-2-update-5-accepted');

  // Step 4.3 - invalid coupon.
  await applyCouponCode(page, invalidCoupon);
  await expect(page.locator('.coupon-box')).toContainText(/cannot be found/i);
  await shot(page, '04-3-invalid-coupon');

  // Step 4.4 - valid coupon.
  await applyCouponCode(page, validCoupon);
  await expect(page.locator('.coupon-box .applied-discount-code')).toContainText(validCoupon);
  await shot(page, '04-4-valid-coupon');

  // Step 4.5 - remove the simple line, set Red/S back to 1.
  await removeCartLine(page, simpleName);
  await expect(cartLines(page)).toHaveCount(1);
  await updateCartLine(page, shirtName, 1);
  await expect(lineFor(page, shirtName).locator('input.qty-input')).toHaveValue('1');
  await expect(page.locator('.cart-total .order-total .value-summary')).toContainText('$180.00');
  await shot(page, '04-5-removed-simple-total-180');

  // Step 5 - guest checkout: missing address is blocked, then complete it.
  await beginCheckout(page);
  await submitMissingRequiredBillingAddress(page);
  await expect(page.locator('.field-validation-error, .message-error').filter({ hasText: /\S/ }).first()).toBeVisible();
  await expect(page).toHaveURL(/checkout\/billingaddress/i);
  await shot(page, '05-1-missing-address-blocked');

  // Client-side validation keeps the blocked form state; reopen the step
  // before entering the complete address (presenter does the same).
  await page.goto('/checkout/billingaddress', { waitUntil: 'domcontentloaded' });
  await completeLocalCheckout(page);
  await expect(page.locator('.order-completed-page')).toBeVisible();
  const orderNumber = (await page.locator('.order-number').innerText()).trim();
  test.info().annotations.push({ type: 'order', description: orderNumber });
  await shot(page, '05-2-order-completed');

  await page.goto('/cart');
  await expect(cartLines(page)).toHaveCount(0);
  await shot(page, '05-3-cart-empty-after-order');
});
