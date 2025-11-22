from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model
from django.utils import timezone

from apps.listings.models import (
    City, Neighborhood, Amenity, Property, PropertyImage,
    Country, PropertyCategory, PaymentFrequency,
)

User = get_user_model()

class Command(BaseCommand):
    help = "Seed demo data (EN/AR) for cities, neighborhoods, amenities, categories, payment freq, and properties."

    def handle(self, *args, **options):
        # ----- Users -----
        agent, _ = User.objects.get_or_create(
            username="agent1",
            defaults={"email": "agent1@example.com", "role": getattr(User.Role, "AGENT", "AGENT")},
        )
        if not agent.has_usable_password():
            agent.set_password("agent123"); agent.save()

        owner, _ = User.objects.get_or_create(
            username="owner1",
            defaults={"email": "owner1@example.com", "role": getattr(User.Role, "OWNER", "OWNER")},
        )
        if not owner.has_usable_password():
            owner.set_password("owner123"); owner.save()

        # ----- Country (optional example) -----
        Country.objects.get_or_create(iso2="SA", defaults={"name_en": "Saudi Arabia", "name_ar": "المملكة العربية السعودية"})

        # ----- Cities -----
        riyadh, _ = City.objects.get_or_create(name_en="Riyadh", name_ar="الرياض")
        jeddah, _ = City.objects.get_or_create(name_en="Jeddah", name_ar="جدة")

        # ----- Neighborhoods -----
        olaya, _    = Neighborhood.objects.get_or_create(city=riyadh, name_en="Olaya",    name_ar="العليا")
        nakheel, _  = Neighborhood.objects.get_or_create(city=riyadh, name_en="Al Nakheel", name_ar="النخيل")
        corniche, _ = Neighborhood.objects.get_or_create(city=jeddah, name_en="Corniche", name_ar="الكورنيش")

        # ----- Amenities (EN/AR) -----
        amen_list = [
            ("Pool", "مسبح"),
            ("Gym", "نادي رياضي"),
            ("Parking", "موقف سيارات"),
            ("Balcony", "شرفة"),
            ("Garden", "حديقة"),
            ("Elevator", "مصعد"),
            ("Security", "أمن"),
            ("Playground", "ملعب"),
        ]
        amen_objs = []
        for en, ar in amen_list:
            a, _ = Amenity.objects.get_or_create(name_en=en, name_ar=ar)
            amen_objs.append(a)

        # ----- Property categories (EN/AR) -----
        categories = [
            ("flat",  {"en": "Flat / Apartment", "ar": "شقة"},               1),
            ("villa", {"en": "Villa",            "ar": "فيلا"},              2),
            ("office",{"en": "Business Office",  "ar": "مكتب"},              3),
            ("shop",  {"en": "Commercial Shop",  "ar": "محل تجاري"},         4),
        ]
        cat_map = {}
        for slug, names, order in categories:
            cat, _ = PropertyCategory.objects.get_or_create(
                slug=slug,
                defaults={"name_en": names["en"], "name_ar": names["ar"], "sort_order": order, "is_active": True},
            )
            # ensure names if the row existed earlier
            changed = False
            if not cat.name_en:
                cat.name_en = names["en"]; changed = True
            if not cat.name_ar:
                cat.name_ar = names["ar"]; changed = True
            if changed:
                cat.save(update_fields=["name_en", "name_ar"])
            cat_map[slug] = cat

        # ----- Payment frequencies -----
        freqs = [
            ("monthly",    1,  {"en": "Monthly",    "ar": "شهري"},    1),
            ("quarterly",  3,  {"en": "Quarterly",  "ar": "ربع سنوي"},2),
            ("yearly",     12, {"en": "Yearly",     "ar": "سنوي"},    3),
        ]
        for code, months, names, order in freqs:
            pf, _ = PaymentFrequency.objects.get_or_create(
                code=code,
                defaults={
                    "months_interval": months,
                    "name_en": names["en"],
                    "name_ar": names["ar"],
                    "sort_order": order,
                    "is_active": True,
                },
            )
            # backfill names if needed
            changed = False
            if not pf.name_en:
                pf.name_en = names["en"]; changed = True
            if not pf.name_ar:
                pf.name_ar = names["ar"]; changed = True
            if changed:
                pf.save(update_fields=["name_en", "name_ar"])

        # ----- Properties -----
        props = [
            dict(
                title="Modern Apartment in Olaya",
                description="2-bedroom apartment with city view.",
                price=1200000, property_type="sale", bedrooms=2, bathrooms=2, area_sqm=120,
                city=riyadh, neighborhood=olaya, category=cat_map["flat"],
                exact_address="King Fahd Rd, Olaya, Riyadh",
                owner=owner, agent=agent, is_published=True, status=Property.Status.PUBLISHED,
                published_at=timezone.now(), is_verified=True,
            ),
            dict(
                title="Luxury Villa with Pool",
                description="5 BR villa with private pool and garden.",
                price=5500000, property_type="sale", bedrooms=5, bathrooms=6, area_sqm=600,
                city=riyadh, neighborhood=nakheel, category=cat_map["villa"],
                exact_address="Al Imam Saud Ibn Abdulaziz Rd, An Nakheel, Riyadh",
                owner=owner, agent=agent, is_published=True, status=Property.Status.PUBLISHED,
                published_at=timezone.now(), is_verified=True,
            ),
            dict(
                title="Beachfront Apartment",
                description="3 BR apartment with sea view.",
                price=250000, property_type="rent", bedrooms=3, bathrooms=3, area_sqm=180,
                city=jeddah, neighborhood=corniche, category=cat_map["flat"],
                exact_address="Corniche Rd, Jeddah",
                owner=owner, agent=agent, is_published=True, status=Property.Status.PUBLISHED,
                published_at=timezone.now(), is_verified=True,
            ),
        ]

        created_count = 0
        for data in props:
            p, created = Property.objects.get_or_create(
                title=data["title"],  # idempotent by title
                defaults=data,
            )
            if created:
                p.amenities.set(amen_objs[:4])  # first few amenities
                created_count += 1

        self.stdout.write(self.style.SUCCESS(f"Seeded: {created_count} new properties; ensured users, cities, neighborhoods, amenities, categories, frequencies."))
