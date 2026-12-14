/*
  Stacks every enabled platform into one table at the lowest grain uploaded
  (day x account x campaign x ad group x ad).
*/

{%- set platforms = [] -%}
{%- for p in ['amazon_ads', 'facebook_ads', 'google_ads', 'microsoft_ads', 'tiktok_ads'] -%}
    {%- if var('gsheet_ads__' ~ p ~ '_enabled', true) -%}
        {%- do platforms.append(p) -%}
    {%- endif -%}
{%- endfor %}

{% for p in platforms %}
select {{ gsheet_ads_columns() }}
from {{ ref('stg_gsheet_ads__' ~ p) }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
