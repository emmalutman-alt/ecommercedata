{#
  Helpers for turning hand-uploaded ad platform exports into the same shape as
  Fivetran's Ad Reporting package (fivetran/dbt_ad_reporting).
#}

{# Text: trim, cast to string, blank -> null #}
{% macro gsheet_ads_to_text(col) -%}
    nullif(trim(cast({{ col }} as {{ dbt.type_string() }})), '')
{%- endmacro %}

{# Numbers: strip $ , % and spaces that spreadsheet exports add; "--" or blank -> null #}
{% macro gsheet_ads_to_number(col) -%}
    {%- set cleaned -%}
        nullif(nullif(replace(replace(replace(replace(trim(cast({{ col }} as {{ dbt.type_string() }})), '$', ''), ',', ''), '%', ''), ' ', ''), ''), '--')
    {%- endset -%}
    {{ dbt.safe_cast(cleaned, dbt.type_numeric()) }}
{%- endmacro %}

{# Dates: works for ISO dates (2026-12-01) or columns Fivetran already typed as date #}
{% macro gsheet_ads_to_date(col) -%}
    {{ dbt.safe_cast(col, api.Column.translate_type('date')) }}
{%- endmacro %}


{#
  gsheet_ads_standardize
  ----------------------
  Takes a CTE whose columns are named raw_* (see any staging model) and returns
  the standardized columns used by every report:

    source_relation, date_day, platform,
    account_id, account_name, campaign_id, campaign_name,
    ad_group_id, ad_group_name, ad_id, ad_name,
    clicks, impressions, spend, conversions, conversions_value

  IDs fall back to names when an export has no ID column (common for Amazon).
#}
{% macro gsheet_ads_standardize(mapped_cte, platform) -%}

cleaned as (
    select
        '{{ var("gsheet_ads__" ~ platform ~ "_schema") }}.{{ var("gsheet_ads__" ~ platform ~ "_table") }}' as source_relation,
        {{ gsheet_ads_to_date('raw_date_day') }} as date_day,
        '{{ platform }}' as platform,

        coalesce({{ gsheet_ads_to_text('raw_account_id') }}, {{ gsheet_ads_to_text('raw_account_name') }}) as account_id,
        {{ gsheet_ads_to_text('raw_account_name') }} as account_name,
        coalesce({{ gsheet_ads_to_text('raw_campaign_id') }}, {{ gsheet_ads_to_text('raw_campaign_name') }}) as campaign_id,
        {{ gsheet_ads_to_text('raw_campaign_name') }} as campaign_name,
        coalesce({{ gsheet_ads_to_text('raw_ad_group_id') }}, {{ gsheet_ads_to_text('raw_ad_group_name') }}) as ad_group_id,
        {{ gsheet_ads_to_text('raw_ad_group_name') }} as ad_group_name,
        coalesce({{ gsheet_ads_to_text('raw_ad_id') }}, {{ gsheet_ads_to_text('raw_ad_name') }}) as ad_id,
        {{ gsheet_ads_to_text('raw_ad_name') }} as ad_name,

        coalesce({{ gsheet_ads_to_number('raw_clicks') }}, 0) as clicks,
        coalesce({{ gsheet_ads_to_number('raw_impressions') }}, 0) as impressions,
        coalesce({{ gsheet_ads_to_number('raw_spend') }}, 0) as spend,
        coalesce({{ gsheet_ads_to_number('raw_conversions') }}, 0) as conversions,
        coalesce({{ gsheet_ads_to_number('raw_conversions_value') }}, 0) as conversions_value,

        _row
    from {{ mapped_cte }}
),

filtered as (
    -- Drops blank rows and the "Total" rows exports add at the bottom
    -- (they have no parseable date or no campaign).
    select *
    from cleaned
    where date_day is not null
      and campaign_id is not null
      and lower(campaign_id) not like 'total%'
),

deduplicated as (
    select
        *,
        row_number() over (
            partition by date_day, account_id, campaign_id, ad_group_id, ad_id
            order by _row desc
        ) as row_rank
    from filtered
)

select
    source_relation,
    date_day,
    platform,
    account_id,
    account_name,
    campaign_id,
    campaign_name,
    ad_group_id,
    ad_group_name,
    ad_id,
    ad_name,
    cast(clicks as {{ dbt.type_bigint() }}) as clicks,
    cast(impressions as {{ dbt.type_bigint() }}) as impressions,
    spend,
    conversions,
    conversions_value
from deduplicated
{% if var('gsheet_ads__deduplicate', true) %}
where row_rank = 1
{% endif %}

{%- endmacro %}


{# Columns every staging model outputs, in order. Used by the union model. #}
{% macro gsheet_ads_columns() -%}
    source_relation, date_day, platform,
    account_id, account_name, campaign_id, campaign_name,
    ad_group_id, ad_group_name, ad_id, ad_name,
    clicks, impressions, spend, conversions, conversions_value
{%- endmacro %}


{#
  Row order used for de-duplication ("keep the row furthest down the sheet").
  Uses _row (Google Sheets connector) or _line (file upload connector) when the
  table has one; otherwise falls back to a generated row number.
#}
{% macro gsheet_ads_row_order(relation) -%}
    {%- set cols = [] -%}
    {%- if execute -%}
        {%- set cols = adapter.get_columns_in_relation(relation) | map(attribute='name') | map('lower') | list -%}
    {%- endif -%}
    {%- if '_row' in cols -%}_row
    {%- elif '_line' in cols -%}_line
    {%- else -%}row_number() over ()
    {%- endif -%}
{%- endmacro %}
