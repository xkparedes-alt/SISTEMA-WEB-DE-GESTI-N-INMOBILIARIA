SELECT orden, objeto, definicion FROM (
SELECT 1 AS orden, 'TABLE '||c.relname AS objeto,
 string_agg(a.attname||' '||format_type(a.atttypid,a.atttypmod)||CASE WHEN a.attnotnull THEN ' NOT NULL' ELSE '' END||COALESCE(' DEFAULT '||pg_get_expr(d.adbin,d.adrelid),'')||CASE WHEN a.attgenerated='s' THEN ' GENERATED' ELSE '' END, ' | ' ORDER BY a.attnum) AS definicion
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace JOIN pg_attribute a ON a.attrelid=c.oid AND a.attnum>0 AND NOT a.attisdropped
LEFT JOIN pg_attrdef d ON d.adrelid=c.oid AND d.adnum=a.attnum
WHERE n.nspname='inmo' AND c.relkind='r' GROUP BY c.relname
UNION ALL
SELECT 2, 'CONSTRAINT '||conrelid::regclass||'.'||conname, pg_get_constraintdef(oid) FROM pg_constraint WHERE connamespace='inmo'::regnamespace
UNION ALL
SELECT 3, 'TYPE '||t.typname, string_agg(e.enumlabel, ',' ORDER BY e.enumsortorder) FROM pg_type t JOIN pg_enum e ON e.enumtypid=t.oid WHERE t.typnamespace='inmo'::regnamespace GROUP BY t.typname
UNION ALL
SELECT 4, 'VIEW '||viewname, definition FROM pg_views WHERE schemaname='inmo'
UNION ALL
SELECT 5, 'FUNCTION '||p.proname, pg_get_functiondef(p.oid) FROM pg_proc p WHERE p.pronamespace='inmo'::regnamespace AND p.prokind='f'
UNION ALL
SELECT 6, 'TRIGGER '||tgname, pg_get_triggerdef(t.oid) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid WHERE c.relnamespace='inmo'::regnamespace AND NOT t.tgisinternal
UNION ALL
SELECT 7, 'POLICY '||tablename||'.'||policyname, cmd||' roles='||array_to_string(roles,',')||' USING '||COALESCE(qual,'-')||' CHECK '||COALESCE(with_check,'-') FROM pg_policies WHERE schemaname='inmo'
UNION ALL
SELECT 8, 'RLS '||relname, relrowsecurity::text||'/'||relforcerowsecurity::text FROM pg_class WHERE relnamespace='inmo'::regnamespace AND relkind='r'
UNION ALL
SELECT 9, 'COUNT', (SELECT string_agg(x,' ') FROM (SELECT 'version='||version() x) s)
) z ORDER BY orden, objeto;
