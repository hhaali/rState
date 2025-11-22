from django.db import migrations

def forwards(apps, schema_editor):
    Property = apps.get_model('listings','Property')
    PropertyCategory = apps.get_model('listings','PropertyCategory')

    # Ensure categories exist (idempotent)
    seed = {
        'flat':  {'en': 'Flat / Apartment', 'ar': 'شقة'},
        'villa': {'en': 'Villa', 'ar': 'فيلا'},
        'office':{'en': 'Business Office', 'ar': 'مكتب'},
        'shop':  {'en': 'Commercial Shop', 'ar': 'محل تجاري'},
    }
    cat_objs = {}
    idx = 0
    for slug, names in seed.items():
        idx += 1
        obj, created = PropertyCategory.objects.get_or_create(
            slug=slug,
            defaults={'names': names, 'sort_order': idx, 'is_active': True}
        )
        if not created and obj.names != names:
            obj.names = names
            obj.save(update_fields=['names'])
        cat_objs[slug] = obj

    import re
    flat_kw   = re.compile(r'(flat|apartment|studio|شقة|استوديو|شقه)', re.I)
    villa_kw  = re.compile(r'(villa|duplex|فيلا|دوبلكس|تاون\s?هاوس|تاون\s?house)', re.I)
    office_kw = re.compile(r'(office|workspace|cowork|مكتب|مكاتب)', re.I)
    shop_kw   = re.compile(r'(shop|store|retail|showroom|محل|معرض|متجر)', re.I)

    def pick(text: str):
        t = (text or '').lower()
        if villa_kw.search(t):  return cat_objs['villa']
        if flat_kw.search(t):   return cat_objs['flat']
        if office_kw.search(t): return cat_objs['office']
        if shop_kw.search(t):   return cat_objs['shop']
        return None

    # Backfill category for properties that don't have one
    for prop in Property.objects.filter(category__isnull=True):
        parts = [getattr(prop, 'title', ''), getattr(prop, 'description', '')]
        for cand in ('kind','category','category_text','type','property_kind','property_category'):
            if hasattr(prop, cand):
                v = getattr(prop, cand, None)
                if isinstance(v, str):
                    parts.append(v)
        chosen = pick(" ".join(parts))
        if chosen:
            prop.category = chosen
            prop.save(update_fields=['category'])

def backwards(apps, schema_editor):
    # Non-destructive: no automatic rollback.
    pass

class Migration(migrations.Migration):

    dependencies = [
        ('listings', '0003_country_paymentfrequency_propertycategory_and_more'),
    ]
    operations = [
        migrations.RunPython(forwards, backwards),
    ]
