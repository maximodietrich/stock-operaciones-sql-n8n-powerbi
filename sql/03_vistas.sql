-- ==========================================
-- LAS 3 VISTAS SQL (Power BI + n8n leen de acá)
-- ==========================================

-- Vista 1: Estado actual del stock
CREATE OR REPLACE VIEW v_estado_stock AS
WITH resumen AS (
    SELECT
        p.productoid,
        p.sku,
        p.nombre,
        p.categoria,
        p.proveedorid,
        p.costo_unitario,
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
        COALESCE(SUM(
            CASE
                WHEN m.tipo = 'SALIDA'
                 AND m.fecha >= CURRENT_DATE - 180
                THEN m.cantidad
                ELSE 0
            END
        ), 0) AS salidas_6m
    FROM productos p
    LEFT JOIN movimientos_stock m ON m.productoid = p.productoid
    WHERE p.activo = TRUE
    GROUP BY
        p.productoid, p.sku, p.nombre, p.categoria,
        p.proveedorid, p.costo_unitario, p.stock_minimo, p.stock_maximo
)
SELECT
    productoid,
    sku,
    nombre,
    categoria,
    proveedorid,
    costo_unitario,
    stock_minimo,
    stock_maximo,
    stock_actual,
    ROUND((stock_actual * costo_unitario)::NUMERIC, 2) AS valor_stock_actual,
    ROUND((salidas_6m / 6.0)::NUMERIC, 2) AS consumo_promedio_mensual,
    CASE
        WHEN salidas_6m > 0
            THEN ROUND(
                ((CASE WHEN stock_actual > 0 THEN stock_actual ELSE 0 END) / (salidas_6m / 180.0))::NUMERIC,
                1
            )
        ELSE NULL
    END AS dias_cobertura,
    CASE
        WHEN stock_actual <= 0            THEN 'Quiebre'
        WHEN stock_actual <= stock_minimo THEN 'Reponer'
        WHEN stock_actual >  stock_maximo THEN 'Sobrestock'
        ELSE 'Normal'
    END AS estado_stock
FROM resumen;


-- Vista 2: Clasificación ABC
CREATE OR REPLACE VIEW v_clasificacion_abc AS
WITH consumo_valorizado AS (
    SELECT
        p.productoid,
        p.sku,
        p.nombre,
        p.categoria,
        COALESCE(SUM(m.cantidad), 0) AS unidades_salidas_6m,
        ROUND(COALESCE(SUM(m.cantidad * p.costo_unitario), 0)::NUMERIC, 2) AS consumo_valorizado
    FROM productos p
    LEFT JOIN movimientos_stock m
           ON m.productoid = p.productoid
          AND m.tipo = 'SALIDA'
          AND m.fecha >= CURRENT_DATE - 180
    WHERE p.activo = TRUE
    GROUP BY p.productoid, p.sku, p.nombre, p.categoria
),
totales AS (
    SELECT
        *,
        SUM(consumo_valorizado) OVER () AS total_valorizado,
        SUM(consumo_valorizado) OVER (ORDER BY consumo_valorizado DESC, productoid ASC) AS acumulado_valorizado
    FROM consumo_valorizado
),
acumulado AS (
    SELECT
        *,
        CASE
            WHEN total_valorizado = 0 THEN 0
            ELSE ROUND((consumo_valorizado * 100.0 / total_valorizado)::NUMERIC, 2)
        END AS pct_individual,
        CASE
            WHEN total_valorizado = 0 THEN 0
            ELSE ROUND((acumulado_valorizado * 100.0 / total_valorizado)::NUMERIC, 2)
        END AS pct_acumulado
    FROM totales
)
SELECT
    productoid,
    sku,
    nombre,
    categoria,
    unidades_salidas_6m,
    consumo_valorizado,
    pct_individual,
    pct_acumulado,
    CASE
        WHEN pct_acumulado <= 80 THEN 'A'
        WHEN pct_acumulado <= 95 THEN 'B'
        ELSE 'C'
    END AS clase_abc
FROM acumulado
ORDER BY consumo_valorizado DESC, productoid ASC;


-- Vista 3: Sugerencia de compra
CREATE OR REPLACE VIEW v_sugerencia_compra AS
WITH en_camino AS (
    SELECT
        productoid,
        SUM(cantidad) AS cantidad_en_camino
    FROM ordenes_compra
    WHERE estado = 'PENDIENTE'
    GROUP BY productoid
)
SELECT
    e.sku,
    e.nombre AS producto,
    a.clase_abc,
    e.estado_stock,
    e.stock_actual,
    COALESCE(oc.cantidad_en_camino, 0) AS cantidad_en_camino,
    e.stock_minimo,
    e.stock_maximo,
    (e.stock_maximo - (e.stock_actual + COALESCE(oc.cantidad_en_camino, 0))) AS cantidad_a_pedir,
    ROUND(
        ((e.stock_maximo - (e.stock_actual + COALESCE(oc.cantidad_en_camino, 0))) * e.costo_unitario)::NUMERIC,
        2
    ) AS inversion_estimada,
    pr.nombre AS proveedor,
    pr.lead_time_dias,
    pr.email_contacto,
    e.dias_cobertura
FROM v_estado_stock e
INNER JOIN v_clasificacion_abc a ON a.productoid = e.productoid
INNER JOIN proveedores pr        ON pr.proveedorid = e.proveedorid
LEFT JOIN en_camino oc           ON oc.productoid = e.productoid
WHERE e.estado_stock IN ('Quiebre', 'Reponer')
  AND (e.stock_actual + COALESCE(oc.cantidad_en_camino, 0)) < e.stock_maximo
ORDER BY
    CASE e.estado_stock WHEN 'Quiebre' THEN 1 ELSE 2 END,
    a.clase_abc ASC,
    CASE WHEN e.dias_cobertura IS NULL THEN 0 ELSE 1 END,
    e.dias_cobertura ASC;

-- ==========================================
-- CHEQUEOS RÁPIDOS (OPCIONAL)
-- ==========================================
-- SELECT estado_stock, COUNT(*) FROM v_estado_stock GROUP BY estado_stock;
-- SELECT clase_abc, COUNT(*), SUM(consumo_valorizado) FROM v_clasificacion_abc GROUP BY clase_abc ORDER BY clase_abc;
-- SELECT * FROM v_sugerencia_compra;