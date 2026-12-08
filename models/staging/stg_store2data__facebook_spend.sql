```sql
-- Store 2 Facebook spend by day and campaign. Columns match the other *__spend models.

with ads as (
    select
        {{ to_id('id') }}          as ad_id,
        {{ to_id('campaign_id') }} as campaign_id,
        row_number() over (partition by {{ to_id('id') }} order by {{ to_ts('updated_time') }} desc nulls last) as rn
    from {{ source('store2data', 'facebook_ads_ad_history') }}
),

campaigns as (
    select
        {{ to_id('id') }} as campaign_id,
        name              as campaign_name,
        row_number() over (partition by {{ to_id('id') }} order by {{ to_ts('updated_time') }} desc nulls last) as rn
    from {{ source('store2data', 'facebook_ads_campaign_history') }}
)

select
    {{ to_date('b.date') }}                        as spend_date,
    'store2data'                                   as store_key,
    'Facebook Ads'                                 as platform,
    'Paid Social'                                  as channel,
    {{ to_id('b.account_id') }}                    as account_id,
    a.campaign_id,
    c.campaign_name,
    sum({{ to_num('b.spend') }})                   as spend,
    sum({{ to_num('b.impressions') }})             as impressions,
    sum({{ to_num('b.inline_link_clicks') }})      as clicks,
    null::numeric                                  as conversions,
    null::numeric                                  as conversions_value
from {{ source('store2data', 'facebook_ads_basic_ad') }} b
left join ads a       on a.ad_id = {{ to_id('b.ad_id') }} and a.rn = 1
left join campaigns c on c.campaign_id = a.campaign_id and c.rn = 1
group by 1, 2, 3, 4, 5, 6, 7
```
