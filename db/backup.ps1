# =====================================================================
#  14-апта. Резервтік көшіру, қалпына келтіру және тексеру
#  1) pg_dump (custom формат) → backup\warehouse_<уақыт>.dump
#  2) Жаңа warehouse_restore дерекқорын құру және pg_restore
#  3) Түпнұсқа мен қалпына келтірілген ДҚ-ның кестелердегі жолдар санын,
#     объектілер санын және бақылау сомасын салыстыру
#  Іске қосу:  powershell -ExecutionPolicy Bypass -File db\backup.ps1
#  (Docker контейнері: warehouse-postgres. Жергілікті PostgreSQL болса,
#   pg_dump/pg_restore/psql командаларын тікелей шақыруға болады.)
# =====================================================================
$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$C = "warehouse-postgres"
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$file = "/backup/warehouse_$stamp.dump"

Write-Host "=== 1. Резервтік көшірме: pg_dump -Fc ===" -ForegroundColor Cyan
$sw = [Diagnostics.Stopwatch]::StartNew()
docker exec $C pg_dump -U postgres -d warehouse_db -Fc --exclude-schema=exp -f $file
$sw.Stop()
docker exec $C ls -lh $file
"Уақыты: {0:N2} с" -f $sw.Elapsed.TotalSeconds

Write-Host "=== 2. Қалпына келтіру: warehouse_restore ===" -ForegroundColor Cyan
docker exec $C psql -U postgres -q -c "SET client_min_messages = warning;" -c "DROP DATABASE IF EXISTS warehouse_restore;" -c "CREATE DATABASE warehouse_restore;"
$sw.Restart()
docker exec $C pg_restore -U postgres -d warehouse_restore --no-owner --role=postgres $file
$sw.Stop()
"Уақыты: {0:N2} с" -f $sw.Elapsed.TotalSeconds

Write-Host "=== 3. Дұрыстығын тексеру ===" -ForegroundColor Cyan
$check = @"
SELECT 'categories' AS tbl, count(*) FROM categories UNION ALL
SELECT 'suppliers', count(*) FROM suppliers UNION ALL
SELECT 'warehouses', count(*) FROM warehouses UNION ALL
SELECT 'employees', count(*) FROM employees UNION ALL
SELECT 'products', count(*) FROM products UNION ALL
SELECT 'product_suppliers', count(*) FROM product_suppliers UNION ALL
SELECT 'stock', count(*) FROM stock UNION ALL
SELECT 'movements', count(*) FROM movements UNION ALL
SELECT 'movement_items', count(*) FROM movement_items UNION ALL
SELECT 'stock_audit', count(*) FROM stock_audit UNION ALL
SELECT 'views+matviews', count(*) FROM pg_class WHERE relkind IN ('v','m') AND relnamespace = 'public'::regnamespace UNION ALL
SELECT 'functions+procs', count(*) FROM pg_proc WHERE pronamespace = 'public'::regnamespace UNION ALL
SELECT 'triggers', count(*) FROM pg_trigger WHERE NOT tgisinternal UNION ALL
SELECT 'md5(stock)', ('x' || substr(md5(string_agg(warehouse_id || ':' || product_id || ':' || quantity, ',' ORDER BY warehouse_id, product_id)), 1, 8))::bit(32)::int FROM stock
ORDER BY 1;
"@
$src = docker exec $C psql -U postgres -d warehouse_db      -At -F "|" -c $check
$dst = docker exec $C psql -U postgres -d warehouse_restore -At -F "|" -c $check

$rows = for ($i = 0; $i -lt $src.Count; $i++) {
    $a = $src[$i].Split("|"); $b = $dst[$i].Split("|")
    [pscustomobject]@{ "Объект" = $a[0]; "Түпнұсқа" = $a[1]; "Қалпына келтірілген" = $b[1];
                       "Сәйкес" = $(if ($a[1] -eq $b[1]) { "✔" } else { "✘" }) }
}
$rows | Format-Table -AutoSize | Out-String
$bad = @($rows | Where-Object { $_."Сәйкес" -ne "✔" }).Count
if ($bad -eq 0) { Write-Host "Қалпына келтіру сәтті: барлық $($rows.Count) көрсеткіш сәйкес келеді." -ForegroundColor Green }
else { Write-Host "Сәйкессіздік табылды: $bad" -ForegroundColor Red }

Write-Host "=== 4. Қалпына келтірілген ДҚ-да триггер жұмысын тексеру ===" -ForegroundColor Cyan
docker exec $C psql -U postgres -d warehouse_restore -c "SELECT quantity AS before FROM stock WHERE warehouse_id=1 AND product_id=1;" -c "BEGIN; CALL sp_register_movement('IN-RST01','IN',1,1,jsonb_build_array(jsonb_build_object('product_id',1,'quantity',10)), p_supplier_id => 1); SELECT quantity FROM stock WHERE warehouse_id=1 AND product_id=1; ROLLBACK;"
