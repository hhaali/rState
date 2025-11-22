from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model
from apps.listings.models import (
    City, Neighborhood, Amenity, Property, Country,
    PropertyCategory, PaymentFrequency
)

User = get_user_model()

class Command(BaseCommand):
    help = "Seed database with demo real estate data"

    def handle(self, *args, **options):
        # 1. Ensure demo agent/owner user exists
        agent, _ = User.objects.get_or_create(
            username="agent1",
            defaults={"email": "agent@example.com", "role": User.Role.AGENT}
        )
        agent.set_password("agent123")
        agent.save()

        owner, _ = User.objects.get_or_create(
            username="owner1",
            defaults={"email": "owner@example.com", "role": User.Role.OWNER}
        )
        owner.set_password("owner123")
        owner.save()

        # 2. Country
        saudi, _ = Country.objects.get_or_create(
            iso2="SA",
            defaults={"name_en": "Saudi Arabia", "name_ar": "السعودية"}
        )

        # 3. Cities & neighborhoods
        riyadh, _ = City.objects.get_or_create(country=saudi, name_en="Riyadh", defaults={"name_ar": "الرياض"})
        jeddah, _ = City.objects.get_or_create(contrry=saudi, name_en="Jeddah", defaults={"name_ar": "جدة"})

        n1, _ = Neighborhood.objects.get_or_create(name_en="Olaya", city=riyadh, defaults={"name_ar": "العلية"})
        n2, _ = Neighborhood.objects.get_or_create(name_en="Al Nakheel", city=riyadh, defaults={"name_ar": "النخيل"})
        n3, _ = Neighborhood.objects.get_or_create(name_en="Corniche", city=jeddah, defaults={"name_ar": "الكورنيش"})

        # 4. Amenities
        amenities = [
            {"name_en": "Pool", "name_ar": "مسبح"},
            {"name_en": "Gym", "name_ar": "نادي رياضي"},
            {"name_en": "Parking", "name_ar": "موقف سيارات"},
            {"name_en": "Balcony", "name_ar": "شرفة"},
            {"name_en": "Garden", "name_ar": "حديقة"},
        ]
        amen_objs = []
        for a in amenities:
            obj, _ = Amenity.objects.get_or_create(name_en=a["name_en"], defaults={"name_ar": a["name_ar"]})
            amen_objs.append(obj)

        # 5. Categories
        flat, _ = PropertyCategory.objects.get_or_create(slug="flat", defaults={"name_en": "Flat", "name_ar": "شقة"})
        villa, _ = PropertyCategory.objects.get_or_create(slug="villa", defaults={"name_en": "Villa", "name_ar": "فيلا"})

        # 6. Payment Frequencies
        monthly, _ = PaymentFrequency.objects.get_or_create(
            code="monthly", defaults={"months_interval": 1, "name_en": "Monthly", "name_ar": "شهري"}
        )

        # 7. Properties
        props = [
            {
                "title": "Modern Apartment in Olaya",
                "description": "2 BR apartment with city view.",
                "price": 1200000,
                "property_type": "sale",
                "bedrooms": 2,
                "bathrooms": 2,
                "area_sqm": 120,
                "country": saudi,
                "city": riyadh,
                "neighborhood": n1,
                "owner": owner,
                "agent": agent,
                "category": flat,
                "is_for_sale": True,
                "sale_price": 1200000,
            },
            {
                "title": "Luxury Villa with Pool",
                "description": "5 BR villa with private pool and garden.",
                "price": 5500000,
                "property_type": "sale",
                "bedrooms": 5,
                "bathrooms": 6,
                "area_sqm": 600,
                "country": saudi,
                "city": riyadh,
                "neighborhood": n2,
                "owner": owner,
                "agent": agent,
                "category": villa,
                "is_for_sale": True,
                "sale_price": 5500000,
            },
            {
                "title": "Beachfront Apartment",
                "description": "3 BR apartment with sea view.",
                "price": 250000,
                "property_type": "rent",
                "bedrooms": 3,
                "bathrooms": 3,
                "area_sqm": 180,
                "country": saudi,
                "city": jeddah,
                "neighborhood": n3,
                "owner": owner,
                "agent": agent,
                "category": flat,
                "is_for_rent": True,
                "rent_price": 250000,
                "rent_frequency": monthly,
            },
        ]

        for data in props:
            p, created = Property.objects.get_or_create(title=data["title"], defaults=data)
            if created:
                p.amenities.set(amen_objs[:3])

        self.stdout.write(self.style.SUCCESS("Seed data created successfully."))