# Copyright 2025 Ecosoft Co., Ltd. (http://ecosoft.co.th)
# License AGPL-3.0 or later (http://www.gnu.org/licenses/agpl).

from odoo import Command, models

MAPPING_TYPE = {
    "inbound": "register_customer_payment_state",
    "outbound": "register_vendor_payment_state",
}


class AccountPaymentRegister(models.TransientModel):
    _inherit = "account.payment.register"

    def _check_payment_draft(self):
        return bool(self.env.company[MAPPING_TYPE.get(self.payment_type)] == "draft")

    def _post_payments(self, to_process, edit_mode=False):
        # Keep the payments in draft instead of posting them. Since 19.0,
        # resetting a posted payment to draft no longer removes its
        # reconciliation, so posting and then resetting would leave the
        # invoices paid. A payment created with a journal entry starts
        # "in_process", so set it back to draft; its entry stays in draft
        # until the payment is posted.
        if self._check_payment_draft():
            payments = self.env["account.payment"].union(
                *(vals["payment"] for vals in to_process)
            )
            payments.filtered(lambda p: p.state != "draft").state = "draft"
            return
        return super()._post_payments(to_process, edit_mode=edit_mode)

    def _reconcile_payments(self, to_process, edit_mode=False):
        # Only link the invoices to their draft payments. The invoices stay
        # open, and account.payment.action_post reconciles them later.
        if self._check_payment_draft():
            for vals in to_process:
                vals["to_reconcile"].move_id.matched_payment_ids = [
                    Command.link(vals["payment"].id)
                ]
            return
        return super()._reconcile_payments(to_process, edit_mode=edit_mode)
