from dateutil.relativedelta import relativedelta
from apps.listings.models import PaymentPlan, Installment

def build_installment_schedule(plan: PaymentPlan):
    """
    Regenerate schedule based on DB-driven months_interval.
    Call after creating/updating PaymentPlan.
    """
    Installment.objects.filter(plan=plan).delete()
    months = plan.frequency.months_interval
    base = plan.principal_amount / plan.num_installments
    d = plan.first_due_on
    for _ in range(plan.num_installments):
        Installment.objects.create(plan=plan, due_on=d, amount=base)
        d = d + relativedelta(months=months)
    if plan.maintenance_deposit and plan.maintenance_deposit > 0:
        Installment.objects.create(
            plan=plan, due_on=plan.first_due_on, amount=plan.maintenance_deposit, is_maintenance=True
            )
