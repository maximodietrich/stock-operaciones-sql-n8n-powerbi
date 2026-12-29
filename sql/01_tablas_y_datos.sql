-- Ejecutar primero conectado a la base 'postgres':
-- CREATE DATABASE stock_operaciones;

-- ==========================================
-- 1. CREACIÓN DE LAS 4 TABLAS
-- ==========================================

CREATE TABLE proveedores (
    proveedorid     SERIAL PRIMARY KEY,
    nombre          VARCHAR(100) NOT NULL UNIQUE,
    lead_time_dias  INT NOT NULL CHECK (lead_time_dias > 0),
    email_contacto  VARCHAR(120) NOT NULL
);

CREATE TABLE productos (
    productoid      SERIAL PRIMARY KEY,
    sku             VARCHAR(20) NOT NULL UNIQUE,
    nombre          VARCHAR(120) NOT NULL,
    categoria       VARCHAR(50) NOT NULL,
    proveedorid     INT NOT NULL REFERENCES proveedores(proveedorid),
    costo_unitario  NUMERIC(12,2) NOT NULL CHECK (costo_unitario > 0),
    stock_minimo    INT NOT NULL CHECK (stock_minimo >= 0),
    stock_maximo    INT NOT NULL,
    activo          BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (stock_maximo > stock_minimo)
);

-- ENTRADA y SALIDA siempre > 0; AJUSTE permite +/- (sobrante o merma), nunca 0
CREATE TABLE movimientos_stock (
    movimientoid    SERIAL PRIMARY KEY,
    productoid      INT NOT NULL REFERENCES productos(productoid),
    tipo            VARCHAR(10) NOT NULL CHECK (tipo IN ('ENTRADA', 'SALIDA', 'AJUSTE')),
    cantidad        INT NOT NULL,
    fecha           DATE NOT NULL,
    motivo          VARCHAR(120) NOT NULL,
    CHECK (
        (tipo IN ('ENTRADA', 'SALIDA') AND cantidad > 0)
        OR (tipo = 'AJUSTE' AND cantidad <> 0)
    )
);

CREATE TABLE ordenes_compra (
    ordenid         SERIAL PRIMARY KEY,
    productoid      INT NOT NULL REFERENCES productos(productoid),
    proveedorid     INT NOT NULL REFERENCES proveedores(proveedorid),
    cantidad        INT NOT NULL CHECK (cantidad > 0),
    fecha_emision   DATE NOT NULL,
    fecha_estimada  DATE NOT NULL,
    estado          VARCHAR(12) NOT NULL CHECK (estado IN ('PENDIENTE', 'RECIBIDA', 'CANCELADA')),
    CHECK (fecha_estimada >= fecha_emision)
);

-- ==========================================
-- 2. CARGA DE PROVEEDORES (6)
-- ==========================================

INSERT INTO proveedores (nombre, lead_time_dias, email_contacto) VALUES
('Distribuidora Sur S.A.',   5,  'compras@distsur.com.ar'),
('TechSupply ARG',           12, 'pedidos@techsupply.com.ar'),
('Insumos del Plata',         7,  'ventas@insumosdelplata.com.ar'),
('Logística Federal',         15, 'oc@logisticafederal.com.ar'),
('Empaques & Packing SRL',    4,  'atencion@empaquespacking.com.ar'),
('Importadora Andes',         21, 'importaciones@andesimp.com.ar');

-- ==========================================
-- 3. CARGA DE PRODUCTOS (35 SKUs)
-- ==========================================

INSERT INTO productos (sku, nombre, categoria, proveedorid, costo_unitario, stock_minimo, stock_maximo, activo) VALUES
-- SKUs 1-5 (quedarán en Quiebre)
('SKU-001', 'Servidor Mini Edge N100',         'Hardware',      6, 480000.00, 10, 30,  TRUE),
('SKU-002', 'Switch Gestionable 24P PoE',      'Redes',         2, 320000.00, 8,  25,  TRUE),
('SKU-003', 'Tóner Láser Alto Rendimiento',    'Impresión',     1,  45000.00, 25, 80,  TRUE),
('SKU-004', 'SSD NVMe 1TB Enterprise',         'Hardware',      6, 135000.00, 15, 50,  TRUE),
('SKU-005', 'Ups Online 1500VA',               'Energía',       4, 290000.00, 6,  20,  TRUE),
-- SKUs 6-13 (quedarán en Reponer)
('SKU-006', 'Router Wi-Fi 6 Dual Band',        'Redes',         2,  95000.00, 15, 50,  TRUE),
('SKU-007', 'Monitor IPS 27" 4K',              'Periféricos',   6, 410000.00, 10, 30,  TRUE),
('SKU-008', 'Cable UTP Cat6 Bobina 305m',      'Redes',         3, 110000.00, 12, 40,  TRUE),
('SKU-009', 'Kit Teclado + Mouse Inalámbrico', 'Periféricos',   1,  38000.00, 30, 100, TRUE),
('SKU-010', 'Fuente ATX 650W 80+ Gold',        'Hardware',      2,  89000.00, 15, 45,  TRUE),
('SKU-011', 'Cámara IP Domo 4MP',              'Seguridad',     4,  76000.00, 18, 60,  TRUE),
('SKU-012', 'Etiquetas Térmicas 100x150mm',    'Insumos',       5,  14500.00, 60, 200, TRUE),
('SKU-013', 'Docking Station USB-C',           'Periféricos',   6, 125000.00, 10, 35,  TRUE),
-- SKUs 14-27 (quedarán en Normal)
('SKU-014', 'Resma Papel A4 75g x500',         'Insumos',       5,   6800.00, 80, 300, TRUE),
('SKU-015', 'Auricular Vincha USB Noise Canc', 'Periféricos',   1,  42000.00, 20, 70,  TRUE),
('SKU-016', 'Memoria RAM 16GB DDR4',           'Hardware',      2,  58000.00, 20, 80,  TRUE),
('SKU-017', 'Patch Cord Cat6 2m',              'Redes',         3,   3900.00, 60, 250, TRUE),
('SKU-018', 'Cinta Embalaje 48mm x 100m',      'Insumos',       5,   2600.00, 80, 300, TRUE),
('SKU-019', 'Lector Código Barras 2D',         'Hardware',      4,  68000.00, 12, 40,  TRUE),
('SKU-020', 'Webcam Full HD 1080p',            'Periféricos',   1,  35000.00, 15, 60,  TRUE),
('SKU-021', 'Stabilizador Tensión 1000VA',     'Energía',       3,  49000.00, 15, 50,  TRUE),
('SKU-022', 'Disco Duro Externo 2TB',          'Hardware',      2,  92000.00, 12, 45,  TRUE),
('SKU-023', 'Bandeja Rack 1U Fija',            'Redes',         3,  24000.00, 15, 55,  TRUE),
('SKU-024', 'Alcohol Isopropílico 1L',         'Mantenimiento', 5,   8500.00, 25, 90,  TRUE),
('SKU-025', 'Rollo Film Stretch 50cm',         'Insumos',       5,  19500.00, 30, 110, TRUE),
('SKU-026', 'Mousepad Ergonómico Gel',         'Periféricos',   1,   9200.00, 25, 100, TRUE),
('SKU-027', 'Regleta Rack 8 Tomas',            'Energía',       3,  31000.00, 15, 50,  TRUE),
-- SKUs 28-35 (quedarán en Sobrestock)
('SKU-028', 'Adaptador HDMI a VGA',            'Accesorios',    1,   7500.00, 20, 60,  TRUE),
('SKU-029', 'Precintos Plásticos x100',        'Insumos',       5,   2100.00, 40, 120, TRUE),
('SKU-030', 'Cable Power Interlock 1.5m',      'Accesorios',    3,   4500.00, 30, 100, TRUE),
('SKU-031', 'Soporte Notebook Aluminio',       'Periféricos',   1,  18000.00, 15, 45,  TRUE),
('SKU-032', 'Conector RJ45 Cat6 Pack x50',     'Redes',         3,   6200.00, 25, 80,  TRUE),
('SKU-033', 'Batería Gel 12V 7Ah',             'Energía',       4,  28000.00, 15, 45,  TRUE),
('SKU-034', 'Limpiador Pantallas 250ml',       'Mantenimiento', 5,   4800.00, 20, 70,  TRUE),
('SKU-035', 'Splitter HDMI 1x2 4K',            'Accesorios',    2,  16500.00, 10, 35,  TRUE);

-- ==========================================
-- 4. AJUSTES PUNTUALES (14 filas)
-- ==========================================

INSERT INTO movimientos_stock (productoid, tipo, cantidad, fecha, motivo) VALUES
(3,  'AJUSTE', -2, CURRENT_DATE - 45, 'Rotura en depósito'),
(7,  'AJUSTE', -1, CURRENT_DATE - 38, 'Devolución dañada'),
(12, 'AJUSTE',  5, CURRENT_DATE - 32, 'Sobrante conteo cíclico'),
(14, 'AJUSTE', -4, CURRENT_DATE - 28, 'Humedad en estantería'),
(16, 'AJUSTE',  2, CURRENT_DATE - 25, 'Reingreso RMA'),
(18, 'AJUSTE',  6, CURRENT_DATE - 21, 'Sobrante conteo cíclico'),
(20, 'AJUSTE', -1, CURRENT_DATE - 19, 'Faltante inventario'),
(22, 'AJUSTE',  1, CURRENT_DATE - 16, 'Sobrante conteo cíclico'),
(24, 'AJUSTE', -3, CURRENT_DATE - 14, 'Merma por envase'),
(25, 'AJUSTE',  4, CURRENT_DATE - 12, 'Sobrante conteo cíclico'),
(28, 'AJUSTE',  3, CURRENT_DATE - 10, 'Sobrante conteo cíclico'),
(29, 'AJUSTE',  8, CURRENT_DATE - 8,  'Ajuste por recuento anual'),
(31, 'AJUSTE', -1, CURRENT_DATE - 5,  'Muestra comercial'),
(33, 'AJUSTE',  2, CURRENT_DATE - 3,  'Sobrante conteo cíclico');

-- ==========================================
-- 5. ÓRDENES DE COMPRA (15 filas)
-- ==========================================

INSERT INTO ordenes_compra (productoid, proveedorid, cantidad, fecha_emision, fecha_estimada, estado) VALUES
-- Pendientes sobre SKUs en Quiebre/Reponer
(1,  6, 15,  CURRENT_DATE - 5,  CURRENT_DATE + 16, 'PENDIENTE'),
(3,  1, 80,  CURRENT_DATE - 2,  CURRENT_DATE + 3,  'PENDIENTE'),
(6,  2, 20,  CURRENT_DATE - 4,  CURRENT_DATE + 8,  'PENDIENTE'),
(9,  1, 40,  CURRENT_DATE - 1,  CURRENT_DATE + 4,  'PENDIENTE'),
(12, 5, 100, CURRENT_DATE - 2,  CURRENT_DATE + 2,  'PENDIENTE'),
-- Históricas recibidas y canceladas
(2,  2, 20,  CURRENT_DATE - 60, CURRENT_DATE - 48, 'RECIBIDA'),
(4,  6, 25,  CURRENT_DATE - 55, CURRENT_DATE - 34, 'RECIBIDA'),
(7,  6, 15,  CURRENT_DATE - 50, CURRENT_DATE - 29, 'RECIBIDA'),
(10, 2, 25,  CURRENT_DATE - 42, CURRENT_DATE - 30, 'RECIBIDA'),
(14, 5, 150, CURRENT_DATE - 38, CURRENT_DATE - 34, 'RECIBIDA'),
(16, 2, 40,  CURRENT_DATE - 35, CURRENT_DATE - 23, 'RECIBIDA'),
(19, 4, 20,  CURRENT_DATE - 30, CURRENT_DATE - 15, 'RECIBIDA'),
(22, 2, 20,  CURRENT_DATE - 25, CURRENT_DATE - 13, 'RECIBIDA'),
(28, 1, 30,  CURRENT_DATE - 20, CURRENT_DATE - 15, 'CANCELADA'),
(31, 1, 20,  CURRENT_DATE - 18, CURRENT_DATE - 13, 'CANCELADA');