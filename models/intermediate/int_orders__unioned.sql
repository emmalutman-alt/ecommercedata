```sql
-- All orders from both stores. Fills a missing order email from the customer record,
-- then assigns the same customer_key used everywhere else.

with orders as (
    select * from {{ ref('stg_shopify2__orders') }}
    {% if var('include_store2data', true) %}
    union all
    select * from {{ ref('stg_store2data__orders') }}
    {% endif %}
),

customers as (
    select store_key, customer_id, email
    from {{ ref('int_customers__unioned') }}
),

joined as (
    select
        o.*,
        coalesce(o.email, c.email) as resolved_email
    from orders o
    left join customers c
        on c.store_key = o.store_key
       and c.customer_id = o.customer_id
)

select
    {{ customer_key('resolved_email', 'store_key', 'coalesce(customer_id, order_id)') }} as customer_key,
    store_key,
    order_id,
    order_name,
    customer_id,
    resolved_email as email,
    ordered_at,
    processed_at,
    cancelled_at,
    currency,
    gross_revenue,
    subtotal,
    discounts,
    tax,
    shipping,
    refunds,
    financial_status,
    source_name,
    sales_channel,
    landing_site,
    referring_site,
    utm_source,
    utm_medium,
    utm_campaign
from joined
```

```sql
-- Ad spend by day, store, platform and campaign.
-- Note: Store 1 Google Ads (the googleadsdata schema) is not included yet;
-- add its staging model here once its table names are confirmed.

with spend as (
    select * from {{ ref('stg_facebook_ads__spend') }}
    {% if var('include_store2data', true) %}
    union all
    select * from {{ ref('stg_store2data__facebook_spend') }}
    union all
    select * from {{ ref('stg_store2data__google_spend') }}
    {% endif %}
)
