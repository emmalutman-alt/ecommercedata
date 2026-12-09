with orders as (
    select * from {{ ref('int_orders__unioned') }}
),

sequenced as (
    select
        md5(store_key || ':' || order_id)              as order_key,
        store_key,
        order_id,
        order_name,
        customer_key,
        customer_id,
        email,
        ordered_at,
        ordered_at::date                               as order_date,
        date_trunc('month', ordered_at)::date          as order_month,
        cancelled_at,
        cancelled_at is not null                       as is_cancelled,
        currency,
        gross_revenue,
        subtotal,
        discounts,
        tax,
        shipping,
        coalesce(refunds, 0)                           as refunds,
        gross_revenue - coalesce(refunds, 0)           as net_revenue,
        financial_status,
        source_name,
        sales_channel,
        landing_site,
        referring_site,
        utm_source,
        utm_medium,
        utm_campaign,
        case when cancelled_at is null then
            row_number() over (
                partition by customer_key, (cancelled_at is null)
                order by ordered_at, order_id
            )
        end                                            as customer_order_number,
        min(ordered_at) filter (where cancelled_at is null)
            over (partition by customer_key)           as customer_first_order_at,
        max(ordered_at) filter (where cancelled_at is null)
            over (partition by customer_key)           as customer_last_order_at
    from orders
)

select
    *,
    customer_order_number = 1 as is_first_order
from sequenced