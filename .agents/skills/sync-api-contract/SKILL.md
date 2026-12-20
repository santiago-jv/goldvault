---
name: sync-api-contract
description: Runbook to keep GoldVault Flutter models, enums, cloud adapter, and UI in strict lockstep whenever goldvault-api endpoints, enums, or /bootstrap payloads change.
---

# Runbook: Sync Flutter App with `goldvault-api` Contract

Whenever `../goldvault-api` changes any enum, field name, `/bootstrap` payload, or `/summary` formula, follow this checklist:

## 1. Enum Wire Parity
Compare `../goldvault-api/app/domain/enums.py` against `lib/models/enums.dart`:
- `MovementType` (`expense`, `income`, `saving`, `transfer`, `adjustment`, `card_payment`, `loan_payment`)
- `MovementStatus` (`paid`, `pending`, `planned`, `cancelled`)
- `PaymentMethod` (`account`, `credit_card`)
- `AccountType` (`bank`, `savings`, `pocket`, `wallet`, `cash`)
- `CurrencyCode` (`COP`, `USD`)

Update `test/domain_enums_and_architecture_test.dart` whenever an enum member is added or changed.

## 2. Bootstrap & Ledger Hydration
Check `lib/services/cloud_adapter.dart` (`ApiCloudAdapter.fetchAll`) and `lib/state/app_state.dart` (`_applyCloudSnapshot`):
- Verify `accounts`, `credit_cards`, `loans`, `recurring`, `spaces`, `goals`, `movements`, `profile`, and `fx_rate_usd_cop` deserialize cleanly.
- Verify optimistic UI updates (`createAccount`, `updateAccount`, `updateCreditCard`, `updateLoan`, `saveMovement`) write the exact JSON keys expected by `../goldvault-api/app/validation/schemas.py` (`extra="forbid"`).

## 3. Summary & Cycle Formula Parity
Verify `GoldVaultState` getters (`monthIncome`, `monthExpense`, `monthSaving`, `monthDebtPayments`, `scheduledLoanPaymentsTotal`, `monthProjectedFreeCash`, `totalSavingsBalanceCop`, `totalPocketsBalanceCop`, `totalLiquidBalanceCop`, `totalDebtCop`) match `../goldvault-api/app/api/routes/summary.py`.

## 4. Verify Both Suites
Run `pytest` in `../goldvault-api` and `flutter test` in `../goldvault` before shipping.
