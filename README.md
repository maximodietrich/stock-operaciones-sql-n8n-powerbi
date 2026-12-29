# Stock Operaciones — Monitoreo de Stock, Alertas y Clasificación ABC

Proyecto end-to-end para gestionar inventario de **35 SKUs y 6 proveedores**: base relacional en **PostgreSQL**, lógica de negocio en **vistas SQL**, automatización de alertas con **n8n + Telegram (`Cajita`)**, y tablero operativo en **Power BI** conectado directo a la base (sin pasar por Excel).

## Arquitectura

```text
PostgreSQL (stock_operaciones) ──► Power BI (2 páginas)
             │
             ▼
  n8n (Schedule diario 08:00)
             │
             ▼
   Telegram Bot — Cajita 📦
```

### Por qué no hay una columna `stock_actual` fija
En sistemas reales el stock se **calcula** sumando entradas, restando salidas y aplicando ajustes sobre `movimientos_stock`. Así se mantiene trazabilidad completa de por qué existe cada unidad en depósito.

## Estructura del repositorio

```text
stock-operaciones-sql-n8n-powerbi/
├── sql/
│   ├── 01_tablas_y_datos.sql          # 4 tablas (PK, FK, CHECK) + proveedores, productos, ajustes y OC
│   ├── 02_movimientos.sql             # 6 meses de movimientos simulados y calibración de estados
│   └── 03_vistas.sql                  # v_estado_stock, v_clasificacion_abc, v_sugerencia_compra
├── n8n/
│   └── flujo_2_alertas_stock.json     # Schedule → v_sugerencia_compra → resumen en Telegram
├── powerbi/
│   └── control_stock_reposicion_abc.pbix
└── img/
    ├── dashboard_pag1.png
    ├── dashboard_pag2.png
    ├── n8n_flujo_alertas.png
    └── telegram_cajita.png
```

## 1. Base de datos y vistas SQL (PostgreSQL)

**4 tablas:**
- `proveedores` (`proveedorid`, `nombre`, `lead_time_dias`, `email_contacto`)
- `productos` (`productoid`, `sku`, `nombre`, `categoria`, `proveedorid`, `costo_unitario`, `stock_minimo`, `stock_maximo`, `activo`)
- `movimientos_stock` (`movimientoid`, `productoid`, `tipo`: `ENTRADA` / `SALIDA` / `AJUSTE`, `cantidad`, `fecha`, `motivo`)
- `ordenes_compra` (`ordenid`, `productoid`, `proveedorid`, `cantidad`, `fecha_emision`, `fecha_estimada`, `estado`: `PENDIENTE` / `RECIBIDA` / `CANCELADA`)

> El `CHECK` de `movimientos_stock` exige `cantidad > 0` para `ENTRADA`/`SALIDA` y `cantidad <> 0` para `AJUSTE` (permite mermas negativas y sobrantes positivos).

**3 vistas que consumen Power BI y n8n:**
1. **`v_estado_stock`**: stock actual (`SUM` con `CASE WHEN`), consumo promedio mensual, días de cobertura y estado (`Quiebre` / `Reponer` / `Normal` / `Sobrestock`).
2. **`v_clasificacion_abc`**: consumo valorizado de los últimos 6 meses, `% acumulado` con `SUM() OVER (...)` y clasificación `A` (≤80%), `B` (80–95%) y `C` (>95%).
3. **`v_sugerencia_compra`**: cruza las dos vistas anteriores con `ordenes_compra` en estado `PENDIENTE` para listar solo qué pedir hoy **sin duplicar mercadería en camino**.

## 2. Automatización en n8n
<img src="img/n8n_flujo_alertas.png" alt="Flujo de alertas en n8n" width="100%">
Disparador diario (08:00 AM) → consulta `v_sugerencia_compra` ordenada por urgencia (`Quiebre` + Clase `A` primero) → agrupa todo en un solo mensaje accionable por Telegram mediante el bot `Cajita`.



### Alerta en Telegram
<img src="img/telegram_cajita.png" alt="Alerta de Telegram - Cajita" width="350">

## 3. Tablero en Power BI

Conectado directo a PostgreSQL (modo Importar) sobre las 3 vistas + `proveedores`.

### Página 1 — Operación y Alertas
KPIs principales (SKUs totales, en quiebre, a reponer, valor inmovilizado e inversión sugerida), tabla priorizada de reposición y filtros por categoría, proveedor y clase ABC.
<img src="img/dashboard_pag1.png" alt="Página 1 - Operación y Alertas" width="100%">
> *Nota:* los saldos de stock negativos en la tabla representan demanda insatisfecha (quiebres acumulados / *backlog*) en los movimientos simulados, y se toman en cuenta para calcular la cantidad sugerida a reponer.

### Página 2 — Clasificación ABC y Cobertura
Gráfico de Pareto (consumo valorizado y `% acumulado`), días de cobertura por SKU y gráfico de dispersión para detectar sobrestock vs. riesgo de quiebre.
<img src="img/dashboard_pag2.png" alt="Página 2 - Clasificación ABC y Cobertura" width="100%">

## Cómo reproducir el proyecto

1. Crear la base `stock_operaciones` en PostgreSQL.
2. Ejecutar los scripts de `sql/` en orden (`01` → `02` → `03`).
3. Importar `n8n/flujo_2_alertas_stock.json`, configurar credenciales de PostgreSQL (`host.docker.internal` si n8n corre en Docker) y tu `chatId` de Telegram.
4. Abrir `powerbi/control_stock_reposicion_abc.pbix` y actualizar la conexión al servidor local.

*Nota: los datos del proyecto son simulados con fines demostrativos. El archivo `.json` no incluye credenciales ni tokens.*
