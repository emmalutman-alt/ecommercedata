## `macros/channels.sql`

```sql
{#- Maps UTMs / referrer / landing page from a Shopify order into a marketing channel -#}
{% macro classify_channel(utm_source, utm_medium, referring_site, landing_site) -%}
    case
        when lower(coalesce({{ utm_medium }}, '')) ~ '(cpc|ppc|paid|cpm)'
             and lower(coalesce({{ utm_source }}, '')) ~ '(google|bing|adwords|microsoft)' then 'Paid Search'
        when lower(coalesce({{ utm_source }}, '')) ~ '(facebook|^fb|instagram|^ig$|meta)'
             and lower(coalesce({{ utm_medium }}, '')) ~ '(cpc|ppc|paid|cpm|ads?$)' then 'Paid Social'
        when lower(coalesce({{ landing_site }}, '')) ~ 'gclid=' then 'Paid Search'
        when lower(coalesce({{ utm_medium }}, '')) ~ 'email'
             or lower(coalesce({{ utm_source }}, '')) ~ '(klaviyo|mailchimp|hubspot|newsletter)' then 'Email'
        when lower(coalesce({{ utm_medium }}, '')) ~ '(cpc|ppc|paid|cpm|display)' then 'Paid Other'
        when lower(coalesce({{ referring_site }}, '')) ~ '(google|bing|duckduckgo|yahoo|ecosia)\.' then 'Organic Search'
        when lower(coalesce({{ referring_site }}, '')) ~ '(facebook|instagram|t\.co|twitter|x\.com|linkedin|pinterest|tiktok|youtube|reddit)' then 'Organic Social'
        when nullif({{ referring_site }}, '') is not null then 'Referral'
        when nullif({{ utm_source }}, '') is not null then 'Other Campaigns'
        else 'Direct'
    end
{%- endmacro %}

{#- Maps HubSpot's analytics source values into the same channel names -#}
{% macro hubspot_channel(source) -%}
    case upper(coalesce({{ source }}, ''))
        when 'ORGANIC_SEARCH' then 'Organic Search'
        when 'PAID_SEARCH' then 'Paid Search'
        when 'PAID_SOCIAL' then 'Paid Social'
        when 'SOCIAL_MEDIA' then 'Organic Social'
        when 'EMAIL_MARKETING' then 'Email'
        when 'REFERRALS' then 'Referral'
        when 'AI_REFERRALS' then 'AI Referral'
        when 'DIRECT_TRAFFIC' then 'Direct'
        when 'OTHER_CAMPAIGNS' then 'Other Campaigns'
        when 'OFFLINE' then 'Offline'
        when '' then null
        else 'Other'
    end
{%- endmacro %}
```