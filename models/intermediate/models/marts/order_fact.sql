```sql
-- One row per store. Shop details come from Shopify; anything in the
-- store_metadata seed (name, brand, region, launch date, notes) is layered on top.

with shops as (
    select
        'shopify2'                       as store_key,
        {{ to_id('id') }}                as shop_id,
        name                             as shop_name,
        myshopify_domain,
        primary_domain_host              as domain,
        currency_code                    as currency,
        iana_timezone                    as timezone,
        shop_address_country             as country,
        created_at::timestamptz          as shop_created_at
    from {{ source('shopify2', 'shop') }}
    where not coalesce(_fivetran_deleted, false)

    {% if var('include_store2data', true) %}
    union all

    select
        'store2data',
        {{ to_id('id') }},
        name,
        myshopify_domain,
        domain,
        currency,
        iana_timezone,
        country,
        {{ to_ts('created_at') }}
    from {{ source('store2data', 'shopify_shop') }}
    where not {{ to_bool('_fivetran_deleted') }}
    {% endif %}
),

metadata as (
    select
        store_key::text                   as store_key,
        nullif(store_name::text, '')      as store_name,
        nullif(brand::text, '')           as brand,
        nullif(region::text, '')          as region,
        nullif(launch_date::text, '')::date as launch_date,
        nullif(notes::text, '')           as notes
    from {{ ref('store_metadata') }}
)

select
    coalesce(s.store_key, m.store_key)          as store_key,
    coalesce(m.store_name, s.shop_name)         as store_name,
    s.shop_id,
    s.shop_name,
    s.myshopify_domain,
    s.domain,
    s.currency,
    s.timezone,
    s.country,
    s.shop_created_at,
    m.brand,
    m.region,
    m.launch_date,
    m.notes
from shops s
full outer join metadata m on m.store_key = s.store_key
```

