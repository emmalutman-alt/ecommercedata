{#-
  Fails when an ad platform is missing from ad_spend_fact, or when its newest
  day of spend is more than `ad_spend__max_days_behind` days older than the
  newest day of any other platform. That catches one connector or sheet that
  stopped updating while the rest carry on. (`dbt source freshness` catches
  everything going stale at once.)

  Each failing row names the platform and the problem.
-#}
{{ config(severity = 'error') }}

{%- set max_days_behind = var('ad_spend__max_days_behind', 3) %}

with expected as (
    select platform
    from (values
        {%- for p in var('ad_spend__expected_platforms', ['Facebook Ads', 'Google Ads', 'TikTok Ads', 'Amazon Ads', 'Microsoft Ads']) %}
        ('{{ p }}'){% if not loop.last %},{% endif %}
        {%- endfor %}
    ) as t(platform)
),

latest as (
    select platform, max(spend_date) as last_spend_date
    from {{ ref('ad_spend_fact') }}
    where spend > 0
    group by 1
),

newest as (
    select max(last_spend_date) as newest_spend_date from latest
)

select
    e.platform,
    l.last_spend_date,
    n.newest_spend_date,
    case
        when l.last_spend_date is null then 'no spend at all'
        else 'more than {{ max_days_behind }} days behind the newest platform'
    end as problem
from expected e
left join latest l on l.platform = e.platform
cross join newest n
where l.last_spend_date is null
   or l.last_spend_date < n.newest_spend_date - {{ max_days_behind }}
