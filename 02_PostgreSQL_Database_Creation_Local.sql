-- =====================================================
-- Sistema Integrado de Gestión de Inventarios y Ventas
-- Base de Datos PostgreSQL - GlobalTech Logistics
-- VERSIÓN ADAPTADA PARA UN SOLO DISCO (REFERENCIA ACADÉMICA)
-- =====================================================

-- NOTA: Este script está adaptado para funcionar en un entorno con un solo disco
-- Los tablespaces simulan la separación lógica entre SSD NVMe y SSD Estándar
-- En un entorno real, estos tablespaces apuntarían a discos físicos diferentes

-- IMPORTANTE: Ejecutar como superusuario de PostgreSQL (postgres)
-- Crear directorios simulados antes de ejecutar:
-- mkdir -p /var/lib/postgresql/simulation/nvme_ssd
-- mkdir -p /var/lib/postgresql/simulation/standard_ssd
-- chown postgres:postgres /var/lib/postgresql/simulation -R

-- Para Windows (ajustar rutas según instalación):
-- Crear: C:\PostgreSQL_Simulation\nvme_ssd
-- Crear: C:\PostgreSQL_Simulation\standard_ssd

\echo '=========================================';
\echo 'CREANDO TABLESPACES OPTIMIZADOS';
\echo '=========================================';

-- =====================================================
-- CREACIÓN DE TABLESPACES SIMULADOS
-- =====================================================

-- Tablespaces para SSD NVMe simulado (alta velocidad, baja latencia)
CREATE TABLESPACE ts_critical
    LOCATION 'C:/PostgreSQL_Simulation/nvme_ssd/critical';

CREATE TABLESPACE ts_inventory_master
    LOCATION 'C:/PostgreSQL_Simulation/nvme_ssd/inventory';

CREATE TABLESPACE ts_transactional
    LOCATION 'C:/PostgreSQL_Simulation/nvme_ssd/transactional';

CREATE TABLESPACE ts_indexes
    LOCATION 'C:/PostgreSQL_Simulation/nvme_ssd/indexes';

-- Tablespaces para SSD Estándar simulado (mayor capacidad, menor costo)
CREATE TABLESPACE ts_historical
    LOCATION 'C:/PostgreSQL_Simulation/standard_ssd/historical';

CREATE TABLESPACE ts_logs
    LOCATION 'C:/PostgreSQL_Simulation/standard_ssd/logs';

CREATE TABLESPACE ts_archive
    LOCATION 'C:/PostgreSQL_Simulation/standard_ssd/archive';

\echo 'Tablespaces creados exitosamente';

-- =====================================================
-- CREACIÓN DE LA BASE DE DATOS
-- =====================================================

-- Crear la base de datos principal
CREATE DATABASE globaltech_logistics_postgresql
    WITH 
    OWNER = postgres
    ENCODING = 'UTF8'
    LC_COLLATE = 'es_ES.UTF-8'
    LC_CTYPE = 'es_ES.UTF-8'
    TABLESPACE = ts_critical
    CONNECTION LIMIT = 100;

\echo 'Base de datos creada: globaltech_logistics_postgresql';

-- Conectar a la nueva base de datos
\c globaltech_logistics_postgresql;

\echo '=========================================';
\echo 'CONFIGURANDO ESQUEMAS Y EXTENSIONES';
\echo '=========================================';

-- =====================================================
-- CONFIGURACIÓN INICIAL
-- =====================================================

-- Crear extensiones necesarias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements";
CREATE EXTENSION IF NOT EXISTS "btree_gin";

-- Crear esquemas organizacionales
CREATE SCHEMA catalog;     -- Catálogos maestros
CREATE SCHEMA inventory;   -- Inventario actual
CREATE SCHEMA movements;   -- Movimientos de inventario
CREATE SCHEMA historical;  -- Datos históricos
CREATE SCHEMA audit;       -- Auditoría y logs
CREATE SCHEMA archive;     -- Archivo de largo plazo

\echo 'Esquemas creados exitosamente';

\echo '=========================================';
\echo 'CREANDO TABLAS MAESTRAS';
\echo '=========================================';

-- =====================================================
-- TABLAS EN TABLESPACE CRÍTICO (Simulando SSD NVMe)
-- =====================================================

-- Catálogo de productos (consultas muy frecuentes)
CREATE TABLE catalog.productos (
    producto_id SERIAL PRIMARY KEY,
    sku VARCHAR(50) UNIQUE NOT NULL,
    nombre VARCHAR(200) NOT NULL,
    descripcion TEXT,
    categoria VARCHAR(100),
    subcategoria VARCHAR(100),
    marca VARCHAR(100),
    modelo VARCHAR(100),
    precio_base DECIMAL(18,2) NOT NULL,
    unidad_medida VARCHAR(20) DEFAULT 'PZA',
    peso_kg DECIMAL(10,3),
    dimensiones JSONB,
    codigo_barras VARCHAR(50),
    estado CHAR(1) DEFAULT 'A' CHECK (estado IN ('A', 'I', 'D')),
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_modificacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    usuario_creacion INTEGER,
    metadatos JSONB
) TABLESPACE ts_critical;

-- Sucursales y ubicaciones
CREATE TABLE catalog.sucursales (
    sucursal_id SERIAL PRIMARY KEY,
    codigo_sucursal VARCHAR(20) UNIQUE NOT NULL,
    nombre VARCHAR(200) NOT NULL,
    direccion TEXT,
    ciudad VARCHAR(100),
    estado VARCHAR(100),
    codigo_postal VARCHAR(10),
    telefono VARCHAR(20),
    email VARCHAR(100),
    gerente VARCHAR(200),
    tipo_sucursal VARCHAR(50) DEFAULT 'TIENDA',
    estado_operacion CHAR(1) DEFAULT 'A',
    fecha_apertura DATE,
    configuracion JSONB
) TABLESPACE ts_critical;

-- Proveedores
CREATE TABLE catalog.proveedores (
    proveedor_id SERIAL PRIMARY KEY,
    codigo_proveedor VARCHAR(20) UNIQUE NOT NULL,
    razon_social VARCHAR(200) NOT NULL,
    rfc VARCHAR(13),
    contacto_principal VARCHAR(200),
    email VARCHAR(100),
    telefono VARCHAR(20),
    direccion TEXT,
    terminos_pago VARCHAR(50),
    dias_credito INTEGER DEFAULT 0,
    calificacion DECIMAL(3,2),
    estado CHAR(1) DEFAULT 'A',
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) TABLESPACE ts_critical;

\echo 'Tablas maestras creadas en tablespace crítico';

\echo '=========================================';
\echo 'CREANDO TABLAS DE INVENTARIO';
\echo '=========================================';

-- =====================================================
-- TABLAS DE INVENTARIO MAESTRO (Simulando SSD NVMe)
-- =====================================================

-- Inventario actual por sucursal
CREATE TABLE inventory.inventario_actual (
    inventario_id SERIAL PRIMARY KEY,
    producto_id INTEGER NOT NULL REFERENCES catalog.productos(producto_id),
    sucursal_id INTEGER NOT NULL REFERENCES catalog.sucursales(sucursal_id),
    cantidad_disponible DECIMAL(15,3) NOT NULL DEFAULT 0,
    cantidad_reservada DECIMAL(15,3) NOT NULL DEFAULT 0,
    cantidad_transito DECIMAL(15,3) NOT NULL DEFAULT 0,
    stock_minimo DECIMAL(15,3) NOT NULL DEFAULT 0,
    stock_maximo DECIMAL(15,3) NOT NULL DEFAULT 0,
    punto_reorden DECIMAL(15,3) NOT NULL DEFAULT 0,
    costo_promedio DECIMAL(18,4) NOT NULL DEFAULT 0,
    ultimo_costo DECIMAL(18,4) NOT NULL DEFAULT 0,
    fecha_ultimo_movimiento TIMESTAMP,
    fecha_ultimo_inventario TIMESTAMP,
    ubicacion_fisica VARCHAR(50),
    lote_actual VARCHAR(50),
    fecha_vencimiento DATE,
    estado_inventario CHAR(1) DEFAULT 'A',
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(producto_id, sucursal_id)
) TABLESPACE ts_inventory_master;

-- Ubicaciones de almacén
CREATE TABLE inventory.ubicaciones (
    ubicacion_id SERIAL PRIMARY KEY,
    sucursal_id INTEGER NOT NULL REFERENCES catalog.sucursales(sucursal_id),
    codigo_ubicacion VARCHAR(20) NOT NULL,
    descripcion VARCHAR(200),
    tipo_ubicacion VARCHAR(50), -- ESTANTERIA, PISO, REFRIGERADO, etc.
    capacidad_maxima DECIMAL(15,3),
    estado CHAR(1) DEFAULT 'A',
    UNIQUE(sucursal_id, codigo_ubicacion)
) TABLESPACE ts_inventory_master;

\echo 'Tablas de inventario creadas';

\echo '=========================================';
\echo 'CREANDO TABLAS TRANSACCIONALES';
\echo '=========================================';

-- =====================================================
-- TABLAS TRANSACCIONALES (Simulando SSD NVMe)
-- =====================================================

-- Movimientos de inventario (transacciones activas)
CREATE TABLE movements.movimientos_inventario (
    movimiento_id BIGSERIAL PRIMARY KEY,
    numero_documento VARCHAR(50) NOT NULL,
    tipo_movimiento VARCHAR(20) NOT NULL, -- ENTRADA, SALIDA, AJUSTE, TRANSFERENCIA
    subtipo_movimiento VARCHAR(50), -- COMPRA, VENTA, DEVOLUCION, MERMA, etc.
    producto_id INTEGER NOT NULL REFERENCES catalog.productos(producto_id),
    sucursal_origen INTEGER REFERENCES catalog.sucursales(sucursal_id),
    sucursal_destino INTEGER REFERENCES catalog.sucursales(sucursal_id),
    cantidad DECIMAL(15,3) NOT NULL,
    costo_unitario DECIMAL(18,4),
    costo_total DECIMAL(18,2),
    precio_venta DECIMAL(18,2),
    lote VARCHAR(50),
    fecha_vencimiento DATE,
    fecha_movimiento TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    usuario_id INTEGER NOT NULL,
    referencia_externa VARCHAR(100), -- Factura, orden de compra, etc.
    observaciones TEXT,
    estado_movimiento CHAR(1) DEFAULT 'P', -- P=Pendiente, C=Confirmado, A=Anulado
    fecha_confirmacion TIMESTAMP,
    usuario_confirmacion INTEGER
) TABLESPACE ts_transactional;

-- Reservas de inventario
CREATE TABLE movements.reservas_inventario (
    reserva_id BIGSERIAL PRIMARY KEY,
    producto_id INTEGER NOT NULL REFERENCES catalog.productos(producto_id),
    sucursal_id INTEGER NOT NULL REFERENCES catalog.sucursales(sucursal_id),
    cantidad_reservada DECIMAL(15,3) NOT NULL,
    tipo_reserva VARCHAR(50) NOT NULL, -- VENTA, TRANSFERENCIA, PRODUCCION
    referencia_documento VARCHAR(100),
    fecha_reserva TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_vencimiento_reserva TIMESTAMP,
    usuario_id INTEGER NOT NULL,
    estado_reserva CHAR(1) DEFAULT 'A', -- A=Activa, L=Liberada, V=Vencida
    fecha_liberacion TIMESTAMP
) TABLESPACE ts_transactional;

\echo 'Tablas transaccionales creadas';

\echo '=========================================';
\echo 'CREANDO TABLAS HISTÓRICAS';
\echo '=========================================';

-- =====================================================
-- TABLAS HISTÓRICAS (Simulando SSD Estándar)
-- =====================================================

-- Movimientos históricos particionados por año
CREATE TABLE historical.movimientos_historico (
    movimiento_historico_id BIGSERIAL,
    movimiento_id BIGINT NOT NULL,
    numero_documento VARCHAR(50) NOT NULL,
    tipo_movimiento VARCHAR(20) NOT NULL,
    producto_id INTEGER NOT NULL,
    sucursal_origen INTEGER,
    sucursal_destino INTEGER,
    cantidad DECIMAL(15,3) NOT NULL,
    costo_unitario DECIMAL(18,4),
    costo_total DECIMAL(18,2),
    fecha_movimiento TIMESTAMP NOT NULL,
    año_movimiento INTEGER GENERATED ALWAYS AS (EXTRACT(YEAR FROM fecha_movimiento)) STORED,
    mes_movimiento INTEGER GENERATED ALWAYS AS (EXTRACT(MONTH FROM fecha_movimiento)) STORED,
    usuario_id INTEGER NOT NULL,
    fecha_archivo TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (movimiento_historico_id, año_movimiento)
) PARTITION BY RANGE (año_movimiento) TABLESPACE ts_historical;

-- Crear particiones para los últimos 5 años
CREATE TABLE historical.movimientos_historico_2020 
    PARTITION OF historical.movimientos_historico 
    FOR VALUES FROM (2020) TO (2021) TABLESPACE ts_historical;

CREATE TABLE historical.movimientos_historico_2021 
    PARTITION OF historical.movimientos_historico 
    FOR VALUES FROM (2021) TO (2022) TABLESPACE ts_historical;

CREATE TABLE historical.movimientos_historico_2022 
    PARTITION OF historical.movimientos_historico 
    FOR VALUES FROM (2022) TO (2023) TABLESPACE ts_historical;

CREATE TABLE historical.movimientos_historico_2023 
    PARTITION OF historical.movimientos_historico 
    FOR VALUES FROM (2023) TO (2024) TABLESPACE ts_historical;

CREATE TABLE historical.movimientos_historico_2024 
    PARTITION OF historical.movimientos_historico 
    FOR VALUES FROM (2024) TO (2025) TABLESPACE ts_historical;

-- Inventario histórico (snapshots mensuales)
CREATE TABLE historical.inventario_historico (
    snapshot_id BIGSERIAL PRIMARY KEY,
    producto_id INTEGER NOT NULL,
    sucursal_id INTEGER NOT NULL,
    año INTEGER NOT NULL,
    mes INTEGER NOT NULL,
    cantidad_final DECIMAL(15,3) NOT NULL,
    costo_promedio DECIMAL(18,4) NOT NULL,
    valor_inventario DECIMAL(18,2) NOT NULL,
    fecha_snapshot TIMESTAMP NOT NULL,
    UNIQUE(producto_id, sucursal_id, año, mes)
) TABLESPACE ts_historical;

\echo 'Tablas históricas creadas con particionamiento';

\echo '=========================================';
\echo 'CREANDO TABLAS DE AUDITORÍA';
\echo '=========================================';

-- =====================================================
-- TABLAS DE AUDITORÍA Y LOGS (Simulando SSD Estándar)
-- =====================================================

-- Auditoría de cambios en inventario
CREATE TABLE audit.auditoria_inventario (
    auditoria_id BIGSERIAL PRIMARY KEY,
    tabla_afectada VARCHAR(100) NOT NULL,
    registro_id BIGINT NOT NULL,
    accion VARCHAR(20) NOT NULL, -- INSERT, UPDATE, DELETE
    valores_anteriores JSONB,
    valores_nuevos JSONB,
    usuario_id INTEGER NOT NULL,
    fecha_accion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    direccion_ip INET,
    aplicacion VARCHAR(100),
    sesion_id VARCHAR(100)
) TABLESPACE ts_logs;

-- Log de errores del sistema
CREATE TABLE audit.log_errores (
    log_id BIGSERIAL PRIMARY KEY,
    nivel_error VARCHAR(20) NOT NULL, -- ERROR, WARNING, INFO
    modulo VARCHAR(100) NOT NULL,
    mensaje TEXT NOT NULL,
    detalle_error JSONB,
    usuario_id INTEGER,
    fecha_error TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    resuelto BOOLEAN DEFAULT FALSE,
    fecha_resolucion TIMESTAMP
) TABLESPACE ts_logs;

\echo 'Tablas de auditoría creadas';

\echo '=========================================';
\echo 'CREANDO ÍNDICES OPTIMIZADOS';
\echo '=========================================';

-- =====================================================
-- ÍNDICES OPTIMIZADOS POR TABLESPACE
-- =====================================================

-- Índices críticos en tablespace de índices (SSD NVMe simulado)
CREATE INDEX CONCURRENTLY idx_productos_sku ON catalog.productos USING btree (sku) TABLESPACE ts_indexes;
CREATE INDEX CONCURRENTLY idx_productos_categoria ON catalog.productos USING btree (categoria, estado) TABLESPACE ts_indexes;
CREATE INDEX CONCURRENTLY idx_productos_busqueda ON catalog.productos USING gin (to_tsvector('spanish', nombre || ' ' || COALESCE(descripcion, ''))) TABLESPACE ts_indexes;

-- Índices de inventario actual
CREATE INDEX CONCURRENTLY idx_inventario_producto_sucursal ON inventory.inventario_actual USING btree (producto_id, sucursal_id) TABLESPACE ts_indexes;
CREATE INDEX CONCURRENTLY idx_inventario_stock_bajo ON inventory.inventario_actual USING btree (sucursal_id) WHERE cantidad_disponible <= punto_reorden TABLESPACE ts_indexes;
CREATE INDEX CONCURRENTLY idx_inventario_fecha_actualizacion ON inventory.inventario_actual USING btree (fecha_actualizacion) TABLESPACE ts_indexes;

-- Índices de movimientos transaccionales
CREATE INDEX CONCURRENTLY idx_movimientos_fecha ON movements.movimientos_inventario USING btree (fecha_movimiento DESC) TABLESPACE ts_indexes;
CREATE INDEX CONCURRENTLY idx_movimientos_producto ON movements.movimientos_inventario USING btree (producto_id, fecha_movimiento DESC) TABLESPACE ts_indexes;
CREATE INDEX CONCURRENTLY idx_movimientos_sucursal ON movements.movimientos_inventario USING btree (sucursal_origen, sucursal_destino) TABLESPACE ts_indexes;
CREATE INDEX CONCURRENTLY idx_movimientos_documento ON movements.movimientos_inventario USING btree (numero_documento) TABLESPACE ts_indexes;

-- Índices para tablas históricas (SSD Estándar simulado)
CREATE INDEX CONCURRENTLY idx_historico_año_mes ON historical.movimientos_historico USING btree (año_movimiento, mes_movimiento) TABLESPACE ts_historical;
CREATE INDEX CONCURRENTLY idx_historico_producto ON historical.movimientos_historico USING btree (producto_id, año_movimiento) TABLESPACE ts_historical;

-- Índices de auditoría
CREATE INDEX CONCURRENTLY idx_auditoria_fecha ON audit.auditoria_inventario USING btree (fecha_accion DESC) TABLESPACE ts_logs;
CREATE INDEX CONCURRENTLY idx_auditoria_tabla_registro ON audit.auditoria_inventario USING btree (tabla_afectada, registro_id) TABLESPACE ts_logs;

\echo 'Índices optimizados creados';

\echo '=========================================';
\echo 'CONFIGURANDO FUNCIONES Y TRIGGERS';
\echo '=========================================';

-- =====================================================
-- FUNCIONES Y TRIGGERS DE AUDITORÍA
-- =====================================================

-- Función para auditoría automática
CREATE OR REPLACE FUNCTION audit.fn_auditoria_inventario()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        INSERT INTO audit.auditoria_inventario (
            tabla_afectada, registro_id, accion, valores_anteriores, usuario_id
        ) VALUES (
            TG_TABLE_SCHEMA || '.' || TG_TABLE_NAME,
            OLD.inventario_id,
            TG_OP,
            row_to_json(OLD),
            COALESCE(current_setting('app.user_id', true)::INTEGER, 0)
        );
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit.auditoria_inventario (
            tabla_afectada, registro_id, accion, valores_anteriores, valores_nuevos, usuario_id
        ) VALUES (
            TG_TABLE_SCHEMA || '.' || TG_TABLE_NAME,
            NEW.inventario_id,
            TG_OP,
            row_to_json(OLD),
            row_to_json(NEW),
            COALESCE(current_setting('app.user_id', true)::INTEGER, 0)
        );
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO audit.auditoria_inventario (
            tabla_afectada, registro_id, accion, valores_nuevos, usuario_id
        ) VALUES (
            TG_TABLE_SCHEMA || '.' || TG_TABLE_NAME,
            NEW.inventario_id,
            TG_OP,
            row_to_json(NEW),
            COALESCE(current_setting('app.user_id', true)::INTEGER, 0)
        );
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Trigger de auditoría para inventario actual
CREATE TRIGGER tr_auditoria_inventario_actual
    AFTER INSERT OR UPDATE OR DELETE ON inventory.inventario_actual
    FOR EACH ROW EXECUTE FUNCTION audit.fn_auditoria_inventario();

-- Función para actualizar fecha de modificación
CREATE OR REPLACE FUNCTION catalog.fn_actualizar_fecha_modificacion()
RETURNS TRIGGER AS $$
BEGIN
    NEW.fecha_modificacion = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger para productos
CREATE TRIGGER tr_productos_fecha_modificacion
    BEFORE UPDATE ON catalog.productos
    FOR EACH ROW EXECUTE FUNCTION catalog.fn_actualizar_fecha_modificacion();

\echo 'Funciones y triggers configurados';

\echo '=========================================';
\echo 'INSERTANDO DATOS DE PRUEBA';
\echo '=========================================';

-- =====================================================
-- DATOS DE PRUEBA
-- =====================================================

-- Insertar sucursales
INSERT INTO catalog.sucursales (codigo_sucursal, nombre, direccion, ciudad, estado, tipo_sucursal) VALUES
('SUC-001', 'Sucursal Centro', 'Av. Principal 123', 'Ciudad de México', 'CDMX', 'TIENDA'),
('SUC-002', 'Sucursal Norte', 'Blvd. Norte 456', 'Monterrey', 'Nuevo León', 'TIENDA'),
('SUC-003', 'Almacén Central', 'Zona Industrial 789', 'Guadalajara', 'Jalisco', 'ALMACEN'),
('SUC-004', 'Sucursal Sur', 'Av. Sur 321', 'Puebla', 'Puebla', 'TIENDA');

-- Insertar proveedores
INSERT INTO catalog.proveedores (codigo_proveedor, razon_social, rfc, contacto_principal, email, terminos_pago, dias_credito) VALUES
('PROV-001', 'Distribuidora Tecnológica SA', 'DTE123456789', 'Juan Pérez', 'ventas@distecnologica.com', 'CREDITO', 30),
('PROV-002', 'Importadora Global SRL', 'IGS987654321', 'María González', 'compras@global.com', 'CONTADO', 0),
('PROV-003', 'Mayorista Nacional Inc', 'MNI456789123', 'Carlos López', 'contacto@mayorista.com', 'CREDITO', 45);

-- Insertar productos
INSERT INTO catalog.productos (sku, nombre, descripcion, categoria, subcategoria, marca, precio_base, unidad_medida, peso_kg) VALUES
('COMP-LAP-001', 'Laptop Dell Inspiron 15 3000', 'Laptop para uso empresarial con procesador Intel i5', 'COMPUTADORAS', 'LAPTOPS', 'DELL', 15999.99, 'PZA', 2.1),
('ACC-MOU-001', 'Mouse Inalámbrico Logitech M705', 'Mouse ergonómico inalámbrico con batería de larga duración', 'ACCESORIOS', 'MOUSE', 'LOGITECH', 599.99, 'PZA', 0.135),
('ACC-TEC-001', 'Teclado Mecánico Corsair K95 RGB', 'Teclado gaming mecánico con iluminación RGB', 'ACCESORIOS', 'TECLADOS', 'CORSAIR', 1299.99, 'PZA', 1.2),
('MON-LED-001', 'Monitor LG 24" Full HD IPS', 'Monitor LED 24 pulgadas resolución 1920x1080', 'MONITORES', 'LED', 'LG', 3499.99, 'PZA', 4.5),
('IMP-LAS-001', 'Impresora HP LaserJet Pro M404n', 'Impresora láser monocromática para oficina', 'IMPRESORAS', 'LASER', 'HP', 4599.99, 'PZA', 8.9);

-- Insertar inventario inicial
INSERT INTO inventory.inventario_actual (producto_id, sucursal_id, cantidad_disponible, stock_minimo, stock_maximo, punto_reorden, costo_promedio, ultimo_costo) VALUES
(1, 1, 25, 5, 50, 10, 14500.00, 14800.00),
(1, 2, 15, 3, 30, 8, 14500.00, 14800.00),
(1, 3, 100, 20, 200, 40, 14500.00, 14800.00),
(2, 1, 50, 10, 100, 20, 450.00, 460.00),
(2, 2, 35, 8, 80, 15, 450.00, 460.00),
(3, 1, 20, 5, 40, 10, 980.00, 1000.00),
(4, 1, 12, 3, 25, 6, 2800.00, 2850.00),
(5, 1, 8, 2, 15, 4, 3200.00, 3250.00);

-- Insertar algunos movimientos de prueba
INSERT INTO movements.movimientos_inventario (numero_documento, tipo_movimiento, subtipo_movimiento, producto_id, sucursal_destino, cantidad, costo_unitario, costo_total, usuario_id, estado_movimiento) VALUES
('COMP-001', 'ENTRADA', 'COMPRA', 1, 3, 50, 14800.00, 740000.00, 1, 'C'),
('COMP-002', 'ENTRADA', 'COMPRA', 2, 1, 100, 460.00, 46000.00, 1, 'C'),
('TRANS-001', 'TRANSFERENCIA', 'REPOSICION', 1, 1, 10, 14800.00, 148000.00, 1, 'C'),
('VENTA-001', 'SALIDA', 'VENTA', 1, 1, 2, 14800.00, 29600.00, 1, 'C'),
('VENTA-002', 'SALIDA', 'VENTA', 2, 1, 5, 460.00, 2300.00, 1, 'C');

\echo 'Datos de prueba insertados exitosamente';

\echo '=========================================';
\echo 'CONFIGURANDO OPTIMIZACIONES';
\echo '=========================================';

-- =====================================================
-- CONFIGURACIONES DE RENDIMIENTO
-- =====================================================

-- Configurar autovacuum para tablas críticas
ALTER TABLE inventory.inventario_actual SET (
    autovacuum_vacuum_scale_factor = 0.1,
    autovacuum_analyze_scale_factor = 0.05,
    autovacuum_vacuum_cost_delay = 10
);

ALTER TABLE movements.movimientos_inventario SET (
    autovacuum_vacuum_scale_factor = 0.2,
    autovacuum_analyze_scale_factor = 0.1
);

-- Crear estadísticas extendidas para consultas complejas
CREATE STATISTICS stats_inventario_producto_sucursal 
    ON producto_id, sucursal_id 
    FROM inventory.inventario_actual;

CREATE STATISTICS stats_movimientos_fecha_producto 
    ON fecha_movimiento, producto_id, tipo_movimiento 
    FROM movements.movimientos_inventario;

-- Actualizar estadísticas
ANALYZE;

\echo 'Optimizaciones configuradas';

\echo '=========================================';
\echo 'EJECUTANDO VALIDACIONES';
\echo '=========================================';

-- =====================================================
-- VALIDACIONES Y VERIFICACIONES
-- =====================================================

-- Verificar tablespaces creados
\echo 'TABLESPACES CREADOS:';
SELECT 
    spcname AS "Tablespace",
    pg_size_pretty(pg_tablespace_size(spcname)) AS "Tamaño",
    spclocation AS "Ubicación"
FROM pg_tablespace 
WHERE spcname LIKE 'ts_%'
ORDER BY spcname;

-- Verificar esquemas creados
\echo '';
\echo 'ESQUEMAS CREADOS:';
SELECT 
    schema_name AS "Esquema",
    schema_owner AS "Propietario"
FROM information_schema.schemata 
WHERE schema_name IN ('catalog', 'inventory', 'movements', 'historical', 'audit', 'archive')
ORDER BY schema_name;

-- Verificar tablas creadas por tablespace
\echo '';
\echo 'TABLAS CREADAS POR TABLESPACE:';
SELECT 
    schemaname AS "Esquema",
    tablename AS "Tabla",
    COALESCE(spcname, 'default') AS "Tablespace",
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS "Tamaño"
FROM pg_tables pt
LEFT JOIN pg_class pc ON pt.tablename = pc.relname
LEFT JOIN pg_tablespace pts ON pc.reltablespace = pts.oid
WHERE schemaname IN ('catalog', 'inventory', 'movements', 'historical', 'audit')
ORDER BY schemaname, tablename;

-- Verificar índices creados
\echo '';
\echo 'ÍNDICES CREADOS:';
SELECT 
    schemaname AS "Esquema",
    tablename AS "Tabla",
    indexname AS "Índice",
    COALESCE(spcname, 'default') AS "Tablespace"
FROM pg_indexes pi
LEFT JOIN pg_class pc ON pi.indexname = pc.relname
LEFT JOIN pg_tablespace pts ON pc.reltablespace = pts.oid
WHERE schemaname IN ('catalog', 'inventory', 'movements', 'historical', 'audit')
ORDER BY schemaname, tablename, indexname;

-- Consulta de prueba
\echo '';
\echo 'CONSULTA DE PRUEBA - INVENTARIO ACTUAL:';
SELECT 
    p.sku,
    p.nombre,
    s.nombre AS sucursal,
    ia.cantidad_disponible,
    ia.stock_minimo,
    CASE 
        WHEN ia.cantidad_disponible <= ia.punto_reorden THEN 'REABASTECER'
        WHEN ia.cantidad_disponible <= ia.stock_minimo THEN 'STOCK BAJO'
        ELSE 'NORMAL'
    END AS estado_stock
FROM inventory.inventario_actual ia
JOIN catalog.productos p ON ia.producto_id = p.producto_id
JOIN catalog.sucursales s ON ia.sucursal_id = s.sucursal_id
ORDER BY s.nombre, p.nombre;

\echo '';
\echo 'CONSULTA DE PRUEBA - MOVIMIENTOS RECIENTES:';
SELECT 
    mi.numero_documento,
    mi.tipo_movimiento,
    mi.subtipo_movimiento,
    p.nombre AS producto,
    s.nombre AS sucursal,
    mi.cantidad,
    mi.fecha_movimiento
FROM movements.movimientos_inventario mi
JOIN catalog.productos p ON mi.producto_id = p.producto_id
LEFT JOIN catalog.sucursales s ON mi.sucursal_destino = s.sucursal_id
ORDER BY mi.fecha_movimiento DESC
LIMIT 10;

\echo '=========================================';
\echo 'BASE DE DATOS POSTGRESQL CREADA EXITOSAMENTE';
\echo '=========================================';
\echo 'Resumen de la implementación:';
\echo '- Base de datos: globaltech_logistics_postgresql';
\echo '- Tablespaces: 7 (simulando SSD NVMe y SSD Estándar)';
\echo '- Esquemas: 6 (catalog, inventory, movements, historical, audit, archive)';
\echo '- Tablas creadas: 12+ (incluyendo particiones)';
\echo '- Índices optimizados: 15+';
\echo '- Funciones y triggers: Auditoría automática configurada';
\echo '- Datos de prueba insertados exitosamente';
\echo '';
\echo 'NOTA: Esta implementación simula la separación de discos usando tablespaces';
\echo 'En un entorno real, los tablespaces apuntarían a discos físicos diferentes';
\echo 'para optimizar el rendimiento según el tipo de almacenamiento.';
\echo '=========================================';