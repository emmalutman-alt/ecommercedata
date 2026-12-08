```sql
-- Store 1 orders (Fivetran Shopify GraphQL connector). Amounts are in shop currency.
-- Column list and order must match stg_store2data__orders so the two can be unioned.

select
    'shopify2'                                          as store_key,
    {{ to_id('id') }}                                   as order_id,
    name                                                as order_name,
    {{ to_id('customer_id') }}                          as customer_id,
    {{ norm_email('email') }}                           as email,
    created_at::timestamptz                             as ordered_at,
    processed_at::timestamptz                           as processed_at,
    cancelled_at::timestamptz                           as cancelled_at,
    currency_code                                       as currency,
    total_price_set_shop_amount::numeric                as gross_revenue,
    subtotal_price_set_shop_amount::numeric             as subtotal,
    total_discounts_set_shop_amount::numeric            as discounts,
    total_tax_set_shop_amount::numeric                  as tax,
    total_shipping_price_set_shop_amount::numeric       as shipping,
    coalesce(total_refunded_set_shop_amount, 0)::numeric as refunds,
    display_financial_status                            as financial_status,
    source_name,
    channel_information_channel_definition_channel_name as sales_channel,
    null::text                                          as landing_site,
    null::text                                          as referring_site,
    null::text                                          as utm_source,
    null::text                                          as utm_medium,
    null::text                                          as utm_campaign
from {{ source('shopify2', 'order') }}
where not coalesce(_fivetran_deleted, false)
  and not coalesce(test, false)
```

