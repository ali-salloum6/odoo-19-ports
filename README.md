# Odoo 19 ports of OCA modules

[![tests](https://github.com/ali-salloum6/odoo-19-ports/actions/workflows/test.yml/badge.svg)](https://github.com/ali-salloum6/odoo-19-ports/actions/workflows/test.yml)

Modules from the [Odoo Community Association (OCA)](https://github.com/OCA), ported from 18.0 to 19.0 with the help of AI coding agents. This repository is not part of the OCA. A port is listed here once the module installs on a fresh Odoo 19 database and its own tests pass, both locally and in CI.

| Module | Source | Ported | Tests on 19.0 | Changes needed |
|---|---|---|---|---|
| [account_payment_state_keep_draft](account_payment_state_keep_draft) | [OCA/account-invoicing, 18.0](https://github.com/OCA/account-invoicing/tree/18.0/account_payment_state_keep_draft) | 29 Nov 2026 | 8 of 8 pass, one of them new | Rewrote the payment wizard override (see below) |
| [sale_partner_order_template](sale_partner_order_template) | [OCA/sale-workflow, 18.0](https://github.com/OCA/sale-workflow/tree/18.0/sale_partner_order_template) | 29 Nov 2026 | 5 of 5 pass | Just the version number |

### account_payment_state_keep_draft

On 18.0 the module let the wizard post and reconcile each payment, then reset it to draft. On 19.0 that leaves the invoices marked as paid, for two reasons:

- Resetting a payment's journal entry to draft no longer removes its reconciliation.
- A payment created with a journal entry starts as "in process" rather than draft.

So 3 of the module's 7 tests failed. The port skips posting and reconciliation when payments should stay in draft: it sets them back to draft and only links them to their invoices. Posting a payment later reconciles it with its invoices, as before. A new test covers paying several invoices at once; it fails on the 18.0 code and passes here. The full change is in [this commit](https://github.com/ali-salloum6/odoo-19-ports/commit/363e729086fb4131f95295a17f9b3b6b342f5f44).

## Run the tests

You need Docker.

```bash
scripts/test.sh account_payment_state_keep_draft
```

The script starts PostgreSQL 16, installs the module on a new database in the official `odoo:19.0` image, runs the module's own tests and prints PASS or FAIL. The full log goes to `logs/`.

## License and credit

Each module keeps its original authors and license, as listed in its `__manifest__.py`. The modules here are AGPL-3; see [LICENSE](LICENSE). The first commit holds the 18.0 originals unchanged, so the history shows every change made for 19.0.
