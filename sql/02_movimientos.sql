-- ==========================================
-- MOVIMIENTOS SIMULADOS (6 MESES) Y CALIBRACIÓN
-- ==========================================

-- Movimientos de SALIDA (6 meses x 35 SKUs = 210 filas)
WITH meses AS (
    SELECT 0 AS m UNION ALL
    SELECT 1 UNION ALL
    SELECT 2 UNION ALL
    SELECT 3 UNION ALL
    SELECT 4 UNION ALL
    SELECT 5
)
INSERT INTO movimientos_stock (productoid, tipo, cantidad, fecha, motivo)
SELECT
    p.productoid,
    'SALIDA',
    CASE
        WHEN p.productoid <= 7  THEN 15 + m.m
        WHEN p.productoid <= 17 THEN  7 + m.m
        ELSE                          2 + CASE WHEN m.m > 2 THEN 1 ELSE 0 END
    END,
    CURRENT_DATE - (m.m * 30),
    'Despacho venta mensual'
FROM productos p
INNER JOIN meses m ON 1 = 1;

-- Movimientos de ENTRADA (5 compras x 35 SKUs = 175 filas)
WITH compras AS (
    SELECT 0 AS m UNION ALL
    SELECT 1 UNION ALL
    SELECT 2 UNION ALL
    SELECT 3 UNION ALL
    SELECT 4
)
INSERT INTO movimientos_stock (productoid, tipo, cantidad, fecha, motivo)
SELECT
    p.productoid,
    'ENTRADA',
    CASE
        WHEN p.productoid <= 7  THEN 16 + c.m
        WHEN p.productoid <= 17 THEN  8 + c.m
        ELSE                          4 + CASE WHEN c.m > 2 THEN 1 ELSE 0 END
    END,
    CURRENT_DATE - (c.m * 34 + 3),
    'Recepción orden de compra'
FROM productos p
INNER JOIN compras c ON 1 = 1;

-- Calibración final para forzar Quiebre / Reponer / Normal / Sobrestock
WITH stock_calculado AS (
    SELECT
        p.productoid,
        p.stock_minimo,
        p.stock_maximo,
        COALESCE(SUM(
            CASE
                WHEN m.tipo = 'ENTRADA' THEN m.cantidad
                WHEN m.tipo = 'SALIDA'  THEN -m.cantidad
                WHEN m.tipo = 'AJUSTE'  THEN m.cantidad
                ELSE 0
            END
        ), 0) AS stock_actual,
        CASE
            WHEN p.productoid <= 5  THEN 0
            WHEN p.productoid <= 13 THEN
                CASE WHEN ROUND((p.stock_minimo * 0.6)::NUMERIC, 0)::INT < 1 THEN 1
                     ELSE ROUND((p.stock_minimo * 0.6)::NUMERIC, 0)::INT
                END
            WHEN p.productoid <= 27 THEN ROUND(((p.stock_minimo + p.stock_maximo) / 2.0)::NUMERIC, 0)::INT
            ELSE ROUND((p.stock_maximo * 1.45)::NUMERIC, 0)::INT
        END AS stock_objetivo
    FROM productos p
    LEFT JOIN movimientos_stock m ON m.productoid = p.productoid
    GROUP BY p.productoid, p.stock_minimo, p.stock_maximo
)
INSERT INTO movimientos_stock (productoid, tipo, cantidad, fecha, motivo)
SELECT
    productoid,
    'AJUSTE',
    stock_objetivo - stock_actual,
    CURRENT_DATE - 1,
    'Ajuste inicial auditoría stock'
FROM stock_calculado
WHERE stock_objetivo - stock_actual <> 0;