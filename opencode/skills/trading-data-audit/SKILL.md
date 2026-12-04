---
name: trading-data-audit
description: Reconcile trade logs, calculate P&L, review fees, and summarize trading records without guessing missing units, contract multipliers, or transaction details.
---

# Trading data audit

## Treat this as accounting, not storytelling
- Preserve the exact source record. Parse date, instrument, side, quantity, price, currency, contract/lot multiplier, and fees separately.
- The user has emphasized that trade logs can mix scales and currencies, and that small arithmetic or unit mistakes make a summary unusable. Never infer units from a large-looking number without evidence.
- Keep INR and USD separate unless an explicit exchange rate and conversion timestamp are given. Don't mix dollars in logs with rupee P&L.
- Distinguish entry, partial exit, final exit, realized P&L, unrealized P&L, exchange/broker charges, funding, and taxes. Do not double-count fees.

## Reconciliation procedure
1. Normalize each fill without losing the original text.
2. Determine position size and average entry from actual fills, accounting for partial exits.
3. Calculate realized gross P&L using the correct instrument direction and multiplier.
4. Subtract the explicitly supplied or verified charges to get net P&L.
5. Reconcile the total against any stated broker/exchange summary; show the difference if it does not match.
6. Mark unknown multiplier, currency, option type, expiry, or fee treatment as unknown and request only the specific missing fact needed.

## Reporting format
For each day, provide a compact, audit-friendly record: date; instrument; fills (buy/sell quantities and prices); gross P&L; charges by category if available; net P&L; and any unresolved discrepancy. Use consistent decimal precision and explicit currency symbols.

## Risk and interpretation
- Do not label a strategy profitable from a small sample. Include fees, slippage, market regime, and sample size when discussing performance.
- Do not invent a trade direction, quantity scale, exchange multiplier, or missing fill to make the arithmetic balance.
- If the supplied numbers conflict, show the calculation and isolate the mismatch; do not force the answer to match the expected total.
