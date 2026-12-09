
with customers as (
    select * from {{ ref('stg_shopify2__customers') }}
    {% if var('include_store2data', true) %}
    union all
    select * from {{ ref('stg_store2data__customers') }}
    {% endif %}
)

select
    {{ customer_key('email', 'store_key', 'customer_id') }} as customer_key,
    *
from customers

