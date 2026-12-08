{# Values of 200 or above and NULL inputs reach the fallback label stored in the listings model. #}
{% macro tag(column) %}
    CASE
        WHEN {{ column }} < 100 THEN 'low'
        WHEN {{ column }} < 200 THEN 'medium'
        ELSE 'heigh'
    END
{% endmacro %}
