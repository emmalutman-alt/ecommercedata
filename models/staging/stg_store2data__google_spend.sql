```sql
-- Store 2 Google Ads spend by day and campaign. Columns match the other *__spend models.

with campaigns as (
    select
        {{ to_id('id') }} as campaign_id,
        name              as campaign_name,
        row_number() over (partition by {{ to_id('id') }} order by {{ to_ts('updated_at') }} desc nulls last) as rn
    from {{ source('store2data', 'google_ads_campaign_history') }}
)

select
    {{ to_date('s.date') }}                        as spend_date,
    'store2data'                                   as store_key,
    'Google Ads'                                   as platform,
    'Paid Search'                                  as channel,
    {{ to_id('s.customer_id') }}                   as account_id,
    {{ to_id('s.id') }}                            as campaign_id,
    c.campaign_name,
    sum({{ to_num('s.cost_micros') }}) / 1000000.0 as spend,
    sum({{ to_num('s.impressions') }})             as impressions,
    sum({{ to_num('s.clicks') }})                  as clicks,
    sum({{ to_num('s.conversions') }})             as conversions,
    sum({{ to_num('s.conversions_value') }})       as conversions_value
from {{ source('store2data', 'google_ads_campaign_stats') }} s
left join campaigns c on c.campaign_id = {{ to_id('s.id') }} and c.rn = 1
group by 1, 2, 3, 4, 5, 6, 7
```
