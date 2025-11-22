from django.core.management.base import BaseCommand
from apps.listings.models import PropertyCategory, PaymentFrequency, Country

class Command(BaseCommand):
    help = "Seed lookup tables (property categories, payment frequencies, sample country)."

    def handle(self, *args, **options):
        categories = [
            ("flat", {"en": "Flat / Apartment", "ar": "شقة"}, 1),
            ("villa", {"en": "Villa", "ar": "فيلا"}, 2),
            ("office", {"en": "Business Office", "ar": "مكتب"}, 3),
            ("shop", {"en": "Commercial Shop", "ar": "محل تجاري"}, 4),
        ]
        for slug, names, sort in categories:
            obj, created = PropertyCategory.objects.get_or_create(slug=slug, defaults={"names": names, "sort_order": sort})
            if not created:
                obj.names = names; obj.sort_order = sort; obj.is_active = True; obj.save()
        self.stdout.write(self.style.SUCCESS("Seeded PropertyCategory"))

        freqs = [
            ("monthly", 1, {"en": "Monthly", "ar": "شهري"}, 1),
            ("quarterly", 3, {"en": "Quarterly", "ar": "ربع سنوي"}, 2),
            ("yearly", 12, {"en": "Yearly", "ar": "سنوي"}, 3),
        ]
        for code, months, names, sort in freqs:
            obj, created = PaymentFrequency.objects.get_or_create(code=code, defaults={"months_interval": months, "names": names, "sort_order": sort})
            if not created:
                obj.months_interval = months; obj.names = names; obj.sort_order = sort; obj.is_active = True; obj.save()
        self.stdout.write(self.style.SUCCESS("Seeded PaymentFrequency"))

        Country.objects.get_or_create(iso2="SA", defaults={"names": {"en": "Saudi Arabia", "ar": "السعودية"}})
        self.stdout.write(self.style.SUCCESS("Seeded Country SA"))
