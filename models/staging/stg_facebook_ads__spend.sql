```sql
-- Store 1 Facebook spend by day and campaign. Columns match the other *__spend models.

with ads as (
    select
        {{ to_id('id') }}          as ad_id,
        {{ to_id('campaign_id') }} as campaign_id,
        row_number() over (partition by id order by updated_time desc) as rn
    from {{ source('facebook_ads', 'ad_history') }}
),

campaigns as (
    select
        {{ to_id('id') }} as campaign_id,
        name              as campaign_name,
        row_number() over (partition by id order by updated_time desc) as rn
    from {{ source('facebook_ads', 'campaign_history') }}
)

select
    b.date::date                    as spend_date,
    'shopify2'                      as store_key,
    'Facebook Ads'                  as platform,
    'Paid Social'                   as channel,
    {{ to_id('b.account_id') }}     as account_id,
    a.campaign_id,
    c.campaign_name,
    sum(b.spend)::numeric           as spend,
    sum(b.impressions)::numeric     as impressions,
    sum(b.inline_link_clicks)::numeric as clicks,
    null::numeric                   as conversions,
    null::numeric                   as conversions_value
from {{ source('facebook_ads', 'basic_ad') }} b
left join ads a       on a.ad_id = {{ to_id('b.ad_id') }} and a.rn = 1
left join campaigns c on c.campaign_id = a.campaign_id and c.rn = 1
group by 1, 2, 3, 4, 5, 6, 7
```
