{# These filters normalize the template argument at compile time. They do not clean values stored in Snowflake. #}
{% macro trimmer(column, node) %}
    {{ column | trim | upper}}
{% endmacro %}
