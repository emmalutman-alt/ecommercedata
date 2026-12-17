{#-
  Facebook purchases per ad per day, from the Fivetran Facebook Ads connector's
  basic_ad_actions (purchase counts) or basic_ad_action_values (purchase revenue).

  Only the action types in var('facebook_ads__purchase_action_types') are summed.
  The default, offsite_conversion.fb_pixel_purchase, is the Meta Pixel purchase
  event. Do not add 'purchase' alongside it: 'purchase' already includes pixel
  purchases, so both together count each order twice.

  If the table has not been synced yet, this returns no rows, so the model still
  builds and the metric comes out null instead of failing the run.
-#}
{% macro facebook_ads_purchases(relation, metric_name) -%}
    {%- set existing = load_relation(relation) if execute else relation -%}
    {%- if existing is none -%}
    select
        cast(null as text)    as ad_id,
        cast(null as date)    as date_day,
        cast(null as numeric) as {{ metric_name }}
    where false
    {%- else -%}
    select
        {{ to_id('ad_id') }}   as ad_id,
        {{ to_date('date') }}  as date_day,
        sum({{ to_num('value') }}) as {{ metric_name }}
    from {{ relation }}
    where action_type in (
        {%- for action_type in var('facebook_ads__purchase_action_types', ['offsite_conversion.fb_pixel_purchase']) -%}
        '{{ action_type }}'{% if not loop.last %}, {% endif %}
        {%- endfor -%}
    )
    group by 1, 2
    {%- endif -%}
{%- endmacro %}
