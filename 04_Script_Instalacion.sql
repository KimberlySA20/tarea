-- =====================================================
-- Script de Instalación y Configuración Completa
-- Sistema Integrado de Gestión de Inventarios y Ventas
-- GlobalTech Logistics
-- =====================================================

-- Este script debe ejecutarse después de crear las bases de datos
-- Incluye configuraciones adicionales, datos de prueba y validaciones

PRINT '=========================================';
PRINT 'INICIANDO CONFIGURACIÓN DEL SISTEMA';
PRINT '=========================================';

-- =====================================================
-- CONFIGURACIONES ADICIONALES PARA SQL SERVER
-- =====================================================

USE [GlobalTechLogistics_SQLSERVER];
GO

PRINT 'Configurando SQL Server...';

-- Crear usuarios y roles de seguridad
CREATE ROLE [VentasRole];
CREATE ROLE [InventarioRole];
CREATE ROLE [AdminRole];
CREATE ROLE [ReportesRole];

-- Asignar permisos por rol
GRANT SELECT, INSERT, UPDATE ON [dbo].[Ventas] TO [VentasRole];
GRANT SELECT, INSERT, UPDATE ON [dbo].[DetalleVentas] TO [VentasRole];
GRANT SELECT, INSERT, UPDATE ON [dbo].[Pagos] TO [VentasRole];
GRANT SELECT ON [dbo].[Productos] TO [VentasRole];
GRANT SELECT ON [dbo].[Clientes] TO [VentasRole];

GRANT SELECT ON [dbo].[VentasHistorico] TO [ReportesRole];
GRANT SELECT ON [dbo].[AuditoriaVentas] TO [ReportesRole];

GRANT ALL ON SCHEMA::[dbo] TO [AdminRole];

-- Crear procedimientos almacenados para operaciones críticas
CREATE PROCEDURE [dbo].[sp_ProcesarVenta]
    @ClienteID INT,
    @SucursalID INT,
    @UsuarioID INT,
    @DetallesVenta NVARCHAR(MAX), -- JSON con detalles
    @VentaID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    
    BEGIN TRY
        -- Insertar venta principal
        INSERT INTO [dbo].[Ventas] ([ClienteID], [SucursalID], [UsuarioID], [NumeroFactura], [SubTotal], [Impuestos], [Total])
        VALUES (@ClienteID, @SucursalID, @UsuarioID, 
                'FACT-' + FORMAT(GETDATE(), 'yyyyMMdd') + '-' + CAST(NEXT VALUE FOR seq_factura AS NVARCHAR(10)),
                0, 0, 0); -- Se calculará después
        
        SET @VentaID = SCOPE_IDENTITY();
        
        -- Aquí se procesarían los detalles desde el JSON
        -- (Implementación completa requeriría parsing del JSON)
        
        COMMIT TRANSACTION;
        PRINT 'Venta procesada exitosamente. ID: ' + CAST(@VentaID AS NVARCHAR(10));
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- Crear secuencia para números de factura
CREATE SEQUENCE seq_factura
    START WITH 1
    INCREMENT BY 1
    MINVALUE 1
    MAXVALUE 999999
    CYCLE;
GO

-- Crear función para calcular totales
CREATE FUNCTION [dbo].[fn_CalcularTotalVenta](@VentaID INT)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @Total DECIMAL(18,2);
    
    SELECT @Total = SUM(Subtotal)
    FROM [dbo].[DetalleVentas]
    WHERE VentaID = @VentaID;
    
    RETURN ISNULL(@Total, 0);
END;
GO

-- Crear trigger para auditoría automática
CREATE TRIGGER [tr_AuditoriaVentas]
ON [dbo].[Ventas]
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    IF EXISTS(SELECT * FROM inserted)
    BEGIN
        INSERT INTO [dbo].[AuditoriaVentas] ([VentaID], [Accion], [ValorNuevo], [UsuarioID], [DireccionIP])
        SELECT i.VentaID, 
               CASE WHEN EXISTS(SELECT * FROM deleted) THEN 'UPDATE' ELSE 'INSERT' END,
               (SELECT * FROM inserted i2 WHERE i2.VentaID = i.VentaID FOR JSON AUTO),
               i.UsuarioID,
               CAST(CONNECTIONPROPERTY('client_net_address') AS NVARCHAR(45))
        FROM inserted i;
    END
    
    IF EXISTS(SELECT * FROM deleted) AND NOT EXISTS(SELECT * FROM inserted)
    BEGIN
        INSERT INTO [dbo].[AuditoriaVentas] ([VentaID], [Accion], [ValorAnterior], [UsuarioID])
        SELECT d.VentaID, 'DELETE',
               (SELECT * FROM deleted d2 WHERE d2.VentaID = d.VentaID FOR JSON AUTO),
               d.UsuarioID
        FROM deleted d;
    END
END;
GO

-- =====================================================
-- DATOS DE PRUEBA PARA SQL SERVER
-- =====================================================

PRINT 'Insertando datos de prueba en SQL Server...';

-- Insertar productos de prueba
INSERT INTO [dbo].[Productos] ([SKU], [Nombre], [Descripcion], [Categoria], [PrecioBase])
VALUES 
    ('PROD-001', 'Laptop Dell Inspiron 15', 'Laptop para uso empresarial', 'COMPUTADORAS', 15999.99),
    ('PROD-002', 'Mouse Inalámbrico Logitech', 'Mouse ergonómico inalámbrico', 'ACCESORIOS', 599.99),
    ('PROD-003', 'Teclado Mecánico RGB', 'Teclado gaming con iluminación', 'ACCESORIOS', 1299.99),
    ('PROD-004', 'Monitor 24" Full HD', 'Monitor LED para oficina', 'MONITORES', 3499.99),
    ('PROD-005', 'Impresora Multifuncional HP', 'Impresora láser a color', 'IMPRESORAS', 4599.99);

-- Insertar clientes de prueba
INSERT INTO [dbo].[Clientes] ([CodigoCliente], [RazonSocial], [RFC], [Email], [TipoCliente])
VALUES 
    ('CLI-001', 'Empresa Tecnológica SA de CV', 'ETE123456789', 'contacto@empresa.com', 'CORPORATIVO'),
    ('CLI-002', 'Juan Pérez González', 'PEGJ850101ABC', 'juan.perez@email.com', 'INDIVIDUAL'),
    ('CLI-003', 'Distribuidora Norte SRL', 'DNO987654321', 'ventas@norte.com', 'DISTRIBUIDOR'),
    ('CLI-004', 'María López Hernández', 'LOHM750215DEF', 'maria.lopez@email.com', 'INDIVIDUAL'),
    ('CLI-005', 'Corporativo Global Inc', 'CGI456789123', 'admin@global.com', 'CORPORATIVO');

-- Insertar ventas de prueba
DECLARE @VentaID1 INT, @VentaID2 INT;

INSERT INTO [dbo].[Ventas] ([NumeroFactura], [ClienteID], [SubTotal], [Impuestos], [Total], [SucursalID], [UsuarioID])
VALUES 
    ('FACT-20241201-001', 1, 15999.99, 2559.99, 18559.98, 1, 1),
    ('FACT-20241201-002', 2, 1899.98, 303.99, 2203.97, 1, 1);

SET @VentaID1 = SCOPE_IDENTITY() - 1;
SET @VentaID2 = SCOPE_IDENTITY();

-- Insertar detalles de ventas
INSERT INTO [dbo].[DetalleVentas] ([VentaID], [ProductoID], [Cantidad], [PrecioUnitario], [Subtotal])
VALUES 
    (@VentaID1, 1, 1, 15999.99, 15999.99),
    (@VentaID2, 2, 1, 599.99, 599.99),
    (@VentaID2, 3, 1, 1299.99, 1299.99);

PRINT 'Datos de prueba insertados en SQL Server.';

-- =====================================================
-- CONFIGURACIÓN POSTGRESQL (Script separado)
-- =====================================================

PRINT '=========================================';
PRINT 'CONFIGURACIÓN POSTGRESQL';
PRINT 'Ejecutar el siguiente script en PostgreSQL:';
PRINT '=========================================';

PRINT '-- Conectar a PostgreSQL y ejecutar:';
PRINT '\c globaltech_logistics_postgresql;';
PRINT '';
PRINT '-- Insertar datos de prueba en catálogos';
PRINT 'INSERT INTO catalog.sucursales (codigo_sucursal, nombre, ciudad, estado, tipo_sucursal)';
PRINT 'VALUES ';
PRINT '    (''SUC-001'', ''Sucursal Centro'', ''Ciudad de México'', ''CDMX'', ''TIENDA''),';
PRINT '    (''SUC-002'', ''Sucursal Norte'', ''Monterrey'', ''Nuevo León'', ''TIENDA''),';
PRINT '    (''SUC-003'', ''Almacén Principal'', ''Guadalajara'', ''Jalisco'', ''ALMACEN'');';
PRINT '';
PRINT '-- Insertar productos en PostgreSQL (sincronizado con SQL Server)';
PRINT 'INSERT INTO catalog.productos (sku, nombre, descripcion, categoria, precio_base)';
PRINT 'VALUES ';
PRINT '    (''PROD-001'', ''Laptop Dell Inspiron 15'', ''Laptop para uso empresarial'', ''COMPUTADORAS'', 15999.99),';
PRINT '    (''PROD-002'', ''Mouse Inalámbrico Logitech'', ''Mouse ergonómico inalámbrico'', ''ACCESORIOS'', 599.99),';
PRINT '    (''PROD-003'', ''Teclado Mecánico RGB'', ''Teclado gaming con iluminación'', ''ACCESORIOS'', 1299.99),';
PRINT '    (''PROD-004'', ''Monitor 24" Full HD'', ''Monitor LED para oficina'', ''MONITORES'', 3499.99),';
PRINT '    (''PROD-005'', ''Impresora Multifuncional HP'', ''Impresora láser a color'', ''IMPRESORAS'', 4599.99);';
PRINT '';
PRINT '-- Insertar inventario inicial';
PRINT 'INSERT INTO inventory.inventario_actual (producto_id, sucursal_id, cantidad_disponible, stock_minimo, stock_maximo)';
PRINT 'VALUES ';
PRINT '    (1, 1, 50, 10, 100),';
PRINT '    (1, 2, 30, 5, 50),';
PRINT '    (2, 1, 200, 50, 500),';
PRINT '    (2, 2, 150, 30, 300),';
PRINT '    (3, 1, 75, 20, 150),';
PRINT '    (4, 1, 25, 5, 50),';
PRINT '    (5, 1, 15, 3, 30);';
PRINT '';
PRINT '-- Insertar movimientos de prueba';
PRINT 'INSERT INTO movements.movimientos_inventario (producto_id, sucursal_id, tipo_movimiento, cantidad, usuario_id)';
PRINT 'VALUES ';
PRINT '    (1, 1, ''ENTRADA'', 50, 1),';
PRINT '    (2, 1, ''ENTRADA'', 200, 1),';
PRINT '    (1, 1, ''SALIDA'', 1, 1),';
PRINT '    (2, 1, ''SALIDA'', 1, 1);';

-- =====================================================
-- VALIDACIONES Y VERIFICACIONES
-- =====================================================

PRINT '=========================================';
PRINT 'EJECUTANDO VALIDACIONES';
PRINT '=========================================';

-- Verificar grupos de archivos en SQL Server
SELECT 
    fg.name AS [Grupo_Archivo],
    f.name AS [Archivo_Logico],
    f.physical_name AS [Ubicacion_Fisica],
    CAST(f.size * 8.0 / 1024 AS DECIMAL(10,2)) AS [Tamaño_MB],
    CASE f.is_read_only WHEN 0 THEN 'Lectura/Escritura' ELSE 'Solo Lectura' END AS [Estado]
FROM sys.filegroups fg
INNER JOIN sys.database_files f ON fg.data_space_id = f.data_space_id
ORDER BY fg.name, f.file_id;

-- Verificar configuración de la base de datos
SELECT 
    name AS [Configuracion],
    value_in_use AS [Valor_Actual]
FROM sys.configurations
WHERE name IN (
    'max degree of parallelism',
    'cost threshold for parallelism',
    'optimize for ad hoc workloads'
)
ORDER BY name;

-- Verificar tablas creadas
SELECT 
    t.name AS [Tabla],
    fg.name AS [Grupo_Archivo],
    p.rows AS [Filas]
FROM sys.tables t
INNER JOIN sys.indexes i ON t.object_id = i.object_id AND i.index_id < 2
INNER JOIN sys.partitions p ON i.object_id = p.object_id AND i.index_id = p.index_id
INNER JOIN sys.allocation_units au ON p.partition_id = au.container_id
INNER JOIN sys.filegroups fg ON au.data_space_id = fg.data_space_id
WHERE t.type = 'U'
ORDER BY t.name;

-- Verificar índices creados
SELECT 
    t.name AS [Tabla],
    i.name AS [Indice],
    fg.name AS [Grupo_Archivo],
    i.type_desc AS [Tipo_Indice]
FROM sys.tables t
INNER JOIN sys.indexes i ON t.object_id = i.object_id
INNER JOIN sys.filegroups fg ON i.data_space_id = fg.data_space_id
WHERE t.type = 'U' AND i.index_id > 0
ORDER BY t.name, i.name;

PRINT '=========================================';
PRINT 'CONFIGURACIÓN COMPLETADA';
PRINT '=========================================';
PRINT 'Próximos pasos:';
PRINT '1. Ejecutar script de PostgreSQL';
PRINT '2. Configurar monitoreo de rendimiento';
PRINT '3. Establecer rutinas de backup';
PRINT '4. Configurar alertas de espacio en disco';
PRINT '5. Realizar pruebas de carga';
PRINT '=========================================';