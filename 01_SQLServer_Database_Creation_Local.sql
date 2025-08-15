-- =====================================================
-- Sistema Integrado de Gestión de Inventarios y Ventas
-- Base de Datos SQL Server - GlobalTech Logistics
-- VERSIÓN ADAPTADA PARA UN SOLO DISCO (REFERENCIA ACADÉMICA)
-- =====================================================

-- NOTA: Este script está adaptado para funcionar en un entorno con un solo disco
-- Las rutas simulan la separación lógica entre SSD NVMe y SSD Estándar
-- En un entorno real, estas rutas apuntarían a discos físicos diferentes

-- Crear directorios simulados para la demostración
-- En PowerShell ejecutar antes del script:
-- New-Item -ItemType Directory -Path "C:\DB_Simulation\SSD_NVMe" -Force
-- New-Item -ItemType Directory -Path "C:\DB_Simulation\SSD_Standard" -Force

-- Crear la base de datos con grupos de archivos optimizados
CREATE DATABASE [GlobalTechLogistics_SQLSERVER]
ON 
-- Grupo PRIMARY (Simulando SSD NVMe) - Para tablas críticas y de consulta frecuente
( NAME = 'GlobalTech_Data_Primary',
  FILENAME = 'C:\DB_Simulation\SSD_NVMe\GlobalTech_Data_Primary.mdf',
  SIZE = 500MB,
  MAXSIZE = 10GB,
  FILEGROWTH = 100MB ),

-- Grupo TRANSACTIONAL (Simulando SSD NVMe) - Para datos transaccionales críticos
FILEGROUP [TRANSACTIONAL]
( NAME = 'GlobalTech_Transactional',
  FILENAME = 'C:\DB_Simulation\SSD_NVMe\GlobalTech_Transactional.ndf',
  SIZE = 1GB,
  MAXSIZE = 20GB,
  FILEGROWTH = 200MB ),

-- Grupo INDEXES (Simulando SSD NVMe) - Para índices críticos
FILEGROUP [INDEXES]
( NAME = 'GlobalTech_Indexes',
  FILENAME = 'C:\DB_Simulation\SSD_NVMe\GlobalTech_Indexes.ndf',
  SIZE = 800MB,
  MAXSIZE = 15GB,
  FILEGROWTH = 150MB ),

-- Grupo HISTORICAL (Simulando SSD Estándar) - Para datos históricos y de gran volumen
FILEGROUP [HISTORICAL]
( NAME = 'GlobalTech_Historical_01',
  FILENAME = 'C:\DB_Simulation\SSD_Standard\GlobalTech_Historical_01.ndf',
  SIZE = 2GB,
  MAXSIZE = 100GB,
  FILEGROWTH = 500MB ),
( NAME = 'GlobalTech_Historical_02',
  FILENAME = 'C:\DB_Simulation\SSD_Standard\GlobalTech_Historical_02.ndf',
  SIZE = 2GB,
  MAXSIZE = 100GB,
  FILEGROWTH = 500MB ),

-- Grupo ARCHIVE (Simulando SSD Estándar) - Para archivos y respaldos de largo plazo
FILEGROUP [ARCHIVE]
( NAME = 'GlobalTech_Archive',
  FILENAME = 'C:\DB_Simulation\SSD_Standard\GlobalTech_Archive.ndf',
  SIZE = 1GB,
  MAXSIZE = 50GB,
  FILEGROWTH = 250MB )

-- Configuración de archivos de LOG
LOG ON 
( NAME = 'GlobalTech_Log_01',
  FILENAME = 'C:\DB_Simulation\SSD_NVMe\GlobalTech_Log_01.ldf',
  SIZE = 1GB,
  MAXSIZE = 50GB,
  FILEGROWTH = 200MB ),
( NAME = 'GlobalTech_Log_02',
  FILENAME = 'C:\DB_Simulation\SSD_Standard\GlobalTech_Log_02.ldf',
  SIZE = 500MB,
  MAXSIZE = 30GB,
  FILEGROWTH = 100MB );

GO

-- Configurar la base de datos para uso óptimo
ALTER DATABASE [GlobalTechLogistics_SQLSERVER] SET RECOVERY FULL;
ALTER DATABASE [GlobalTechLogistics_SQLSERVER] SET AUTO_CLOSE OFF;
ALTER DATABASE [GlobalTechLogistics_SQLSERVER] SET AUTO_SHRINK OFF;
ALTER DATABASE [GlobalTechLogistics_SQLSERVER] SET AUTO_CREATE_STATISTICS ON;
ALTER DATABASE [GlobalTechLogistics_SQLSERVER] SET AUTO_UPDATE_STATISTICS ON;
ALTER DATABASE [GlobalTechLogistics_SQLSERVER] SET PAGE_VERIFY CHECKSUM;

GO

USE [GlobalTechLogistics_SQLSERVER];
GO

PRINT '=========================================';
PRINT 'CREANDO ESTRUCTURA DE TABLAS';
PRINT '=========================================';

-- =====================================================
-- CREACIÓN DE TABLAS OPTIMIZADAS POR GRUPO DE ARCHIVOS
-- =====================================================

-- TABLAS EN GRUPO PRIMARY (Simulando SSD NVMe) - Catálogos y configuración
CREATE TABLE [dbo].[Productos] (
    [ProductoID] INT IDENTITY(1,1) PRIMARY KEY,
    [SKU] NVARCHAR(50) NOT NULL UNIQUE,
    [Nombre] NVARCHAR(200) NOT NULL,
    [Descripcion] NVARCHAR(MAX),
    [Categoria] NVARCHAR(100),
    [PrecioBase] DECIMAL(18,2) NOT NULL,
    [Estado] CHAR(1) DEFAULT 'A',
    [FechaCreacion] DATETIME2 DEFAULT GETDATE(),
    [FechaModificacion] DATETIME2 DEFAULT GETDATE()
) ON [PRIMARY];

CREATE TABLE [dbo].[Clientes] (
    [ClienteID] INT IDENTITY(1,1) PRIMARY KEY,
    [CodigoCliente] NVARCHAR(20) NOT NULL UNIQUE,
    [RazonSocial] NVARCHAR(200) NOT NULL,
    [RFC] NVARCHAR(13),
    [Email] NVARCHAR(100),
    [Telefono] NVARCHAR(20),
    [Direccion] NVARCHAR(500),
    [TipoCliente] NVARCHAR(20) DEFAULT 'REGULAR',
    [Estado] CHAR(1) DEFAULT 'A',
    [FechaRegistro] DATETIME2 DEFAULT GETDATE()
) ON [PRIMARY];

-- TABLAS EN GRUPO TRANSACTIONAL (Simulando SSD NVMe) - Transacciones activas
CREATE TABLE [dbo].[Ventas] (
    [VentaID] INT IDENTITY(1,1) PRIMARY KEY,
    [NumeroFactura] NVARCHAR(20) NOT NULL UNIQUE,
    [ClienteID] INT NOT NULL,
    [FechaVenta] DATETIME2 NOT NULL DEFAULT GETDATE(),
    [SubTotal] DECIMAL(18,2) NOT NULL,
    [Impuestos] DECIMAL(18,2) NOT NULL,
    [Total] DECIMAL(18,2) NOT NULL,
    [Estado] NVARCHAR(20) DEFAULT 'PENDIENTE',
    [SucursalID] INT NOT NULL,
    [UsuarioID] INT NOT NULL,
    FOREIGN KEY ([ClienteID]) REFERENCES [dbo].[Clientes]([ClienteID])
) ON [TRANSACTIONAL];

CREATE TABLE [dbo].[DetalleVentas] (
    [DetalleVentaID] INT IDENTITY(1,1) PRIMARY KEY,
    [VentaID] INT NOT NULL,
    [ProductoID] INT NOT NULL,
    [Cantidad] DECIMAL(10,3) NOT NULL,
    [PrecioUnitario] DECIMAL(18,2) NOT NULL,
    [Descuento] DECIMAL(5,2) DEFAULT 0,
    [Subtotal] DECIMAL(18,2) NOT NULL,
    FOREIGN KEY ([VentaID]) REFERENCES [dbo].[Ventas]([VentaID]),
    FOREIGN KEY ([ProductoID]) REFERENCES [dbo].[Productos]([ProductoID])
) ON [TRANSACTIONAL];

CREATE TABLE [dbo].[Pagos] (
    [PagoID] INT IDENTITY(1,1) PRIMARY KEY,
    [VentaID] INT NOT NULL,
    [FechaPago] DATETIME2 NOT NULL DEFAULT GETDATE(),
    [Monto] DECIMAL(18,2) NOT NULL,
    [MetodoPago] NVARCHAR(50) NOT NULL,
    [Referencia] NVARCHAR(100),
    [Estado] NVARCHAR(20) DEFAULT 'PROCESADO',
    FOREIGN KEY ([VentaID]) REFERENCES [dbo].[Ventas]([VentaID])
) ON [TRANSACTIONAL];

-- TABLAS EN GRUPO HISTORICAL (Simulando SSD Estándar) - Datos históricos
CREATE TABLE [dbo].[VentasHistorico] (
    [VentaHistoricoID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [VentaID] INT NOT NULL,
    [NumeroFactura] NVARCHAR(20) NOT NULL,
    [ClienteID] INT NOT NULL,
    [FechaVenta] DATETIME2 NOT NULL,
    [Total] DECIMAL(18,2) NOT NULL,
    [Estado] NVARCHAR(20),
    [SucursalID] INT NOT NULL,
    [Año] AS YEAR([FechaVenta]) PERSISTED,
    [Mes] AS MONTH([FechaVenta]) PERSISTED,
    [FechaArchivo] DATETIME2 DEFAULT GETDATE()
) ON [HISTORICAL];

CREATE TABLE [dbo].[AuditoriaVentas] (
    [AuditoriaID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [VentaID] INT NOT NULL,
    [Accion] NVARCHAR(20) NOT NULL,
    [ValorAnterior] NVARCHAR(MAX),
    [ValorNuevo] NVARCHAR(MAX),
    [UsuarioID] INT NOT NULL,
    [FechaAccion] DATETIME2 DEFAULT GETDATE(),
    [DireccionIP] NVARCHAR(45)
) ON [HISTORICAL];

-- TABLAS EN GRUPO ARCHIVE (Simulando SSD Estándar) - Archivos de largo plazo
CREATE TABLE [dbo].[VentasArchivo] (
    [ArchivoID] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [VentaOriginalID] INT NOT NULL,
    [DatosVenta] NVARCHAR(MAX) NOT NULL,
    [FechaArchivo] DATETIME2 DEFAULT GETDATE(),
    [AñoArchivo] INT NOT NULL,
    [Comprimido] BIT DEFAULT 0
) ON [ARCHIVE];

GO

PRINT '=========================================';
PRINT 'CREANDO ÍNDICES OPTIMIZADOS';
PRINT '=========================================';

-- =====================================================
-- ÍNDICES OPTIMIZADOS POR GRUPO DE ARCHIVOS
-- =====================================================

-- Índices en grupo INDEXES (Simulando SSD NVMe) para consultas críticas
CREATE NONCLUSTERED INDEX [IX_Productos_SKU] ON [dbo].[Productos] ([SKU]) ON [INDEXES];
CREATE NONCLUSTERED INDEX [IX_Clientes_CodigoCliente] ON [dbo].[Clientes] ([CodigoCliente]) ON [INDEXES];
CREATE NONCLUSTERED INDEX [IX_Ventas_FechaVenta] ON [dbo].[Ventas] ([FechaVenta]) ON [INDEXES];
CREATE NONCLUSTERED INDEX [IX_Ventas_ClienteID] ON [dbo].[Ventas] ([ClienteID]) ON [INDEXES];
CREATE NONCLUSTERED INDEX [IX_DetalleVentas_ProductoID] ON [dbo].[DetalleVentas] ([ProductoID]) ON [INDEXES];

-- Índices para tablas históricas en SSD Estándar simulado
CREATE NONCLUSTERED INDEX [IX_VentasHistorico_Año_Mes] ON [dbo].[VentasHistorico] ([Año], [Mes]) ON [HISTORICAL];
CREATE NONCLUSTERED INDEX [IX_AuditoriaVentas_FechaAccion] ON [dbo].[AuditoriaVentas] ([FechaAccion]) ON [HISTORICAL];

GO

PRINT '=========================================';
PRINT 'INSERTANDO DATOS DE PRUEBA';
PRINT '=========================================';

-- =====================================================
-- DATOS DE PRUEBA
-- =====================================================

-- Insertar productos de prueba
INSERT INTO [dbo].[Productos] ([SKU], [Nombre], [Descripcion], [Categoria], [PrecioBase])
VALUES 
    ('PROD-001', 'Laptop Dell Inspiron 15', 'Laptop para uso empresarial', 'COMPUTADORAS', 15999.99),
    ('PROD-002', 'Mouse Inalámbrico Logitech', 'Mouse ergonómico inalámbrico', 'ACCESORIOS', 599.99),
    ('PROD-003', 'Teclado Mecánico RGB', 'Teclado gaming con iluminación', 'ACCESORIOS', 1299.99),
    ('PROD-004', 'Monitor 24" Full HD', 'Monitor LED para oficina', 'MONITORES', 3499.99),
    ('PROD-005', 'Impresora Multifuncional HP', 'Impresora láser a color', 'IMPRESORAS', 4599.99);

PRINT 'Productos insertados: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

-- Insertar clientes de prueba
INSERT INTO [dbo].[Clientes] ([CodigoCliente], [RazonSocial], [RFC], [Email], [TipoCliente])
VALUES 
    ('CLI-001', 'Empresa Tecnológica SA de CV', 'ETE123456789', 'contacto@empresa.com', 'CORPORATIVO'),
    ('CLI-002', 'Juan Pérez González', 'PEGJ850101ABC', 'juan.perez@email.com', 'INDIVIDUAL'),
    ('CLI-003', 'Distribuidora Norte SRL', 'DNO987654321', 'ventas@norte.com', 'DISTRIBUIDOR'),
    ('CLI-004', 'María López Hernández', 'LOHM750215DEF', 'maria.lopez@email.com', 'INDIVIDUAL'),
    ('CLI-005', 'Corporativo Global Inc', 'CGI456789123', 'admin@global.com', 'CORPORATIVO');

PRINT 'Clientes insertados: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

-- Insertar ventas de prueba
INSERT INTO [dbo].[Ventas] ([NumeroFactura], [ClienteID], [SubTotal], [Impuestos], [Total], [SucursalID], [UsuarioID])
VALUES 
    ('FACT-20241201-001', 1, 15999.99, 2559.99, 18559.98, 1, 1),
    ('FACT-20241201-002', 2, 1899.98, 303.99, 2203.97, 1, 1),
    ('FACT-20241201-003', 3, 3499.99, 559.99, 4059.98, 2, 1);

PRINT 'Ventas insertadas: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

-- Insertar detalles de ventas
INSERT INTO [dbo].[DetalleVentas] ([VentaID], [ProductoID], [Cantidad], [PrecioUnitario], [Subtotal])
VALUES 
    (1, 1, 1, 15999.99, 15999.99),
    (2, 2, 1, 599.99, 599.99),
    (2, 3, 1, 1299.99, 1299.99),
    (3, 4, 1, 3499.99, 3499.99);

PRINT 'Detalles de venta insertados: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

-- Insertar algunos datos históricos de ejemplo
INSERT INTO [dbo].[VentasHistorico] ([VentaID], [NumeroFactura], [ClienteID], [FechaVenta], [Total], [Estado], [SucursalID])
VALUES 
    (1, 'FACT-20241201-001', 1, '2024-12-01', 18559.98, 'COMPLETADA', 1),
    (2, 'FACT-20241201-002', 2, '2024-12-01', 2203.97, 'COMPLETADA', 1);

PRINT 'Datos históricos insertados: ' + CAST(@@ROWCOUNT AS NVARCHAR(10));

GO

PRINT '=========================================';
PRINT 'EJECUTANDO VALIDACIONES';
PRINT '=========================================';

-- =====================================================
-- VALIDACIONES Y VERIFICACIONES
-- =====================================================

-- Verificar grupos de archivos creados
PRINT 'GRUPOS DE ARCHIVOS CREADOS:';
SELECT 
    fg.name AS [Grupo_Archivo],
    f.name AS [Archivo_Logico],
    f.physical_name AS [Ubicacion_Fisica],
    CAST(f.size * 8.0 / 1024 AS DECIMAL(10,2)) AS [Tamaño_MB],
    CASE f.is_read_only WHEN 0 THEN 'Lectura/Escritura' ELSE 'Solo Lectura' END AS [Estado]
FROM sys.filegroups fg
INNER JOIN sys.database_files f ON fg.data_space_id = f.data_space_id
ORDER BY fg.name, f.file_id;

PRINT '';
PRINT 'TABLAS CREADAS POR GRUPO DE ARCHIVOS:';
-- Verificar tablas creadas y su ubicación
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
ORDER BY fg.name, t.name;

PRINT '';
PRINT 'ÍNDICES CREADOS:';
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
ORDER BY fg.name, t.name, i.name;

PRINT '';
PRINT 'CONSULTA DE PRUEBA - VENTAS CON DETALLES:';
-- Consulta de prueba para verificar funcionamiento
SELECT 
    v.NumeroFactura,
    c.RazonSocial,
    v.FechaVenta,
    v.Total,
    COUNT(dv.DetalleVentaID) as [Productos]
FROM [dbo].[Ventas] v
INNER JOIN [dbo].[Clientes] c ON v.ClienteID = c.ClienteID
LEFT JOIN [dbo].[DetalleVentas] dv ON v.VentaID = dv.VentaID
GROUP BY v.NumeroFactura, c.RazonSocial, v.FechaVenta, v.Total
ORDER BY v.FechaVenta DESC;

GO

PRINT '=========================================';
PRINT 'BASE DE DATOS CREADA EXITOSAMENTE';
PRINT '=========================================';
PRINT 'Resumen de la implementación:';
PRINT '- Base de datos: GlobalTechLogistics_SQLSERVER';
PRINT '- Grupos de archivos: 5 (PRIMARY, TRANSACTIONAL, INDEXES, HISTORICAL, ARCHIVE)';
PRINT '- Tablas creadas: 8';
PRINT '- Índices optimizados: 7';
PRINT '- Datos de prueba insertados exitosamente';
PRINT '';
PRINT 'NOTA: Esta implementación simula la separación de discos usando directorios';
PRINT 'En un entorno real, los grupos apuntarían a discos físicos diferentes';
PRINT 'para optimizar el rendimiento según el tipo de almacenamiento.';
PRINT '=========================================';