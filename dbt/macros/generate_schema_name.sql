-- Par defaut dbt ecrirait dans "staging_marts" : on garde le nom exact du schema demande.
{% macro generate_schema_name(custom_schema_name, node) -%}
    {{ custom_schema_name | trim if custom_schema_name else target.schema }}
{%- endmacro %}
