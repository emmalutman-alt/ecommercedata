select
    'shopify'                    as store_key,
    {{ to_id('id') }}             as customer_id,
    {{ norm_email('email') }}     as email,
    first_name,
    last_name,
    phone,
    created_at::timestamptz       as customer_created_at,
    email_marketing_consent_state as email_marketing_state,
    state                         as account_state
from {{ source('shopify_raw', 'customer') }}
where not coalesce(_fivetran_deleted, false)
