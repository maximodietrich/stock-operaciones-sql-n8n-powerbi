# Stock Operaciones — Monitoreo de Stock, Alertas y Clasificación ABC

Proyecto end-to-end para gestionar inventario de **35 SKUs y 6 proveedores**: base relacional en **PostgreSQL**, lógica de negocio en **vistas SQL**, automatización de carga y alertas con **n8n + Telegram (`Cajita`)**, y tablero operativo en **Power BI** conectado directo a la base (sin pasar por Excel).

---

## Arquitectura

```text
Formulario Web (n8n) ──► PostgreSQL (stock_operaciones) ──► Power BI (2 páginas)
                                 │
                                 ▼
                    n8n (Schedule diario 08:00)
                                 │
                                 ▼
                    Telegram Bot — Cajita 📦




[img/dashboard_pag1.png]
Markdown
[img/dashboard_pag2.png]
Markdown
[img/telegram_cajita.jpg]
