```sql
-- Store 2 customers. Column order matches stg_shopify2__customers.

select
    'store2data'                  as store_key,
    {{ to_id('id') }}             as customer_id,
    {{ norm_email('email') }}     as email,
    nullif(first_name, '')        as first_name,
    nullif(last_name, '')         as last_name,
    nullif(phone::text, '')       as phone,
    {{ to_ts('created_at') }}     as customer_created_at,
    email_marketing_consent_state as email_marketing_state,
    state                         as account_state
from {{ source('store2data', 'shopify_customer') }}
```

