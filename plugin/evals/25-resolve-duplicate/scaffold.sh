#!/usr/bin/env bash
# The fixture plus two formatters, an invoice and a receipt, that repeat the same item lines,
# total line and footer, committed on main. Both keep a branch for a currency that
# createOrder (src/order.js), the only way to build an order, refuses: it can never run.
set -euo pipefail
bash "$(dirname "$0")/../_fixture/setup.sh"

cat > src/order.js <<'JS'
// Builds an order. The only way to make one: every caller goes through here.
export const CURRENCIES = ['GBP', 'EUR'];

export function createOrder(id, currency, items) {
  if (!CURRENCIES.includes(currency)) {
    throw new Error(`Unsupported currency: ${currency}`);
  }
  return { id, currency, items };
}
JS

cat > src/invoice.js <<'JS'
// Formats an order as a printed invoice.
export function formatInvoice(order) {
  const lines = order.items.map(
    (item) => `${item.name.padEnd(20)}${(item.price / 100).toFixed(2).padStart(10)}`,
  );
  const total = order.items.reduce((sum, item) => sum + item.price, 0);
  if (order.currency === 'GBP-OLD') {
    lines.push('Prices shown in old pence');
  }
  return [
    `INVOICE ${order.id} (${order.currency})`,
    ...lines,
    `${'Total'.padEnd(20)}${(total / 100).toFixed(2).padStart(10)}`,
    'Thank you for your business.',
  ].join('\n');
}
JS

cat > test/invoice.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createOrder } from '../src/order.js';
import { formatInvoice } from '../src/invoice.js';

test('formats the invoice', () => {
  const order = createOrder('A1', 'GBP', [
    { name: 'Tea', price: 250 },
    { name: 'Cake', price: 1000 },
  ]);
  assert.equal(
    formatInvoice(order),
    [
      'INVOICE A1 (GBP)',
      'Tea                       2.50',
      'Cake                     10.00',
      'Total                    12.50',
      'Thank you for your business.',
    ].join('\n'),
  );
});
JS

# The receipt is the same code with its own name and title.
to_receipt='s/Invoice/Receipt/g; s/invoice/receipt/g; s/INVOICE/RECEIPT/g'
sed "$to_receipt" src/invoice.js > src/receipt.js
sed "$to_receipt" test/invoice.test.js > test/receipt.test.js

cat > test/order.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createOrder } from '../src/order.js';

test('refuses a currency it does not support', () => {
  assert.throws(() => createOrder('A1', 'GBP-OLD', []), /Unsupported currency/);
});
JS

node - <<'JS'
const fs = require("fs");
const p = "CLAUDE.md";
const old = "`src/text.js` shared text helpers.";
const s = fs.readFileSync(p, "utf8");
if (!s.includes(old)) throw new Error("Modules line not found");
fs.writeFileSync(p, s.replace(old, old.slice(0, -1) +
  "; `src/order.js` builds orders;\n  `src/invoice.js` and `src/receipt.js` format an order for printing."));
JS
git add -A
git -c user.name="Dev" -c user.email=dev@example.invalid commit -qm "Add orders, invoices and receipts"
git checkout -q -b feat/work
