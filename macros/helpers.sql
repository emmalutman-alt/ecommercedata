## `macros/helpers.sql`

```sql
{#- Casting helpers. store2data was loaded from files, so its columns may arrive
    as text. These macros cast safely whether the column is text or already typed. -#}

{% macro to_num(col) -%}
    nullif(trim(({{ col }})::text), '')::numeric
{%- endmacro %}

{% macro to_ts(col) -%}
    nullif(trim(({{ col }})::text), '')::timestamptz
{%- endmacro %}

{% macro to_date(col) -%}
    nullif(trim(({{ col }})::text), '')::date
{%- endmacro %}

{% macro to_bool(col) -%}
    (coalesce(lower(trim(({{ col }})::text)), 'false') in ('true', 't', '1', 'yes', 'y'))
{%- endmacro %}

{#- IDs as clean text; strips a trailing ".0" that file loads sometimes add -#}
{% macro to_id(col) -%}
    nullif(regexp_replace(trim(({{ col }})::text), '\.0+$', ''), '')
{%- endmacro %}

{% macro norm_email(col) -%}
    nullif(lower(trim(({{ col }})::text)), '')
{%- endmacro %}

{#- One key per person across Shopify stores and HubSpot: the email when we have it,
    otherwise a source-specific fallback so nobody is dropped -#}
{% macro customer_key(email, source, id) -%}
    case
        when ({{ email }}) is not null then md5({{ email }})
        else md5(({{ source }}) || ':' || ({{ id }}))
    end
{%- endmacro %}
```

