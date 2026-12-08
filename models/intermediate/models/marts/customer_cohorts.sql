```sql
-- Retention and LTV by acquisition month, first-touch channel and first-purchase store.
-- One row per cohort x months-since-first-purchase (month 0 = acquisition month).

with first_purchase as (
    select
        customer_key,
        store_key                              as acquisition_store_key,
        date_trunc('month', ordered_at)::date  as cohort_month
    from {{ ref('order_fact') }}
    where is_first_order
),

customers as (
    select
        fp.customer_key,
        fp.cohort_month,
        fp.acquisition_store_key,
        a.first_touch_channel as acquisition_channel
    from first_purchase fp
    left join {{ ref('customer_channel_attribution') }} a on a.customer_key = fp.customer_key
),

cohort_sizes as (
    select cohort_month, acquisition_channel, acquisition_store_key, count(*) as cohort_size
    from customers
    group by 1, 2, 3
),

activity as (
    select
        c.cohort_month,
        c.acquisition_channel,
        c.acquisition_store_key,
        ((date_part('year', o.order_month) - date_part('year', c.cohort_month)) * 12
          + (date_part('month', o.order_month) - date_part('month', c.cohort_month)))::int
                                       as months_since_acquisition,
        count(distinct o.customer_key) as active_customers,
        count(*)                       as orders,
        sum(o.net_revenue)             as net_revenue
    from customers c
    join {{ ref('order_fact') }} o
      on o.customer_key = c.customer_key
     and not o.is_cancelled
    group by 1, 2, 3, 4
)

select
    a.cohort_month,
    a.acquisition_channel,
    a.acquisition_store_key,
    a.months_since_acquisition,
    s.cohort_size,
    a.active_customers,
    a.orders,
    a.net_revenue,
    round(a.active_customers::numeric / nullif(s.cohort_size, 0), 4) as retention_rate,
    sum(a.net_revenue) over (
        partition by a.cohort_month, a.acquisition_channel, a.acquisition_store_key
        order by a.months_since_acquisition
    )                                                                as cumulative_net_revenue,
    round(
        sum(a.net_revenue) over (
            partition by a.cohort_month, a.acquisition_channel, a.acquisition_store_key
            order by a.months_since_acquisition
        ) / nullif(s.cohort_size, 0), 2
    )                                                                as cumulative_ltv_per_customer
from activity a
join cohort_sizes s
  on s.cohort_month = a.cohort_month
 and s.acquisition_channel is not distinct from a.acquisition_channel
 and s.acquisition_store_key = a.acquisition_store_key
```

