# Instrucciones de Instalación - Sistema de Inventarios y Ventas
## GlobalTech Logistics - Versión Académica

### Requisitos Previos

1. **SQL Server 2019 o superior** (Developer, Express o Standard Edition)
2. **PostgreSQL 12 o superior**
3. **Permisos de administrador** en el sistema
4. **Espacio en disco**: Mínimo 5GB libres

---

## Paso 1: Preparación del Entorno

### 1.1 Crear Directorios para SQL Server

Abrir **PowerShell como Administrador** y ejecutar:

```powershell
# Crear directorios simulados para SQL Server
New-Item -ItemType Directory -Path "C:\DB_Simulation\SSD_NVMe" -Force
New-Item -ItemType Directory -Path "C:\DB_Simulation\SSD_Standard" -Force

# Verificar creación
Get-ChildItem "C:\DB_Simulation" -Recurse
```

### 1.2 Crear Directorios para PostgreSQL

```powershell
# Crear directorios simulados para PostgreSQL
New-Item -ItemType Directory -Path "C:\PostgreSQL_Simulation\nvme_ssd\critical" -Force
New-Item -ItemType Directory -Path "C:\PostgreSQL_Simulation\nvme_ssd\inventory" -Force
New-Item -ItemType Directory -Path "C:\PostgreSQL_Simulation\nvme_ssd\transactional" -Force
New-Item -ItemType Directory -Path "C:\PostgreSQL_Simulation\nvme_ssd\indexes" -Force
New-Item -ItemType Directory -Path "C:\PostgreSQL_Simulation\standard_ssd\historical" -Force
New-Item -ItemType Directory -Path "C:\PostgreSQL_Simulation\standard_ssd\logs" -Force
New-Item -ItemType Directory -Path "C:\PostgreSQL_Simulation\standard_ssd\archive" -Force

# Verificar creación
Get-ChildItem "C:\PostgreSQL_Simulation" -Recurse
```

---

## Paso 2: Instalación de SQL Server

### 2.1 Ejecutar Script de SQL Server

1. Abrir **SQL Server Management Studio (SSMS)**
2. Conectarse a la instancia de SQL Server
3. Abrir el archivo: `01_SQLServer_Database_Creation_Local.sql`
4. **Ejecutar el script completo** (F5)

### 2.2 Verificación SQL Server

Ejecutar la siguiente consulta para verificar:

```sql
-- Verificar base de datos creada
SELECT name FROM sys.databases WHERE name = 'GlobalTechLogistics_SQLSERVER';

-- Verificar grupos de archivos
USE GlobalTechLogistics_SQLSERVER;
SELECT fg.name AS FileGroup, f.name AS LogicalName, f.physical_name AS PhysicalPath
FROM sys.filegroups fg
INNER JOIN sys.database_files f ON fg.data_space_id = f.data_space_id;
```

---

## Paso 3: Instalación de PostgreSQL

### 3.1 Configurar Permisos (Solo en Linux/Mac)

**NOTA**: En Windows, omitir este paso.

```bash
# Solo para sistemas Linux/Mac
sudo chown postgres:postgres /var/lib/postgresql/simulation -R
sudo chmod 750 /var/lib/postgresql/simulation -R
```

### 3.2 Ejecutar Script de PostgreSQL

1. Abrir **pgAdmin** o conectarse via **psql**
2. Conectarse como usuario **postgres** (superusuario)
3. Abrir el archivo: `02_PostgreSQL_Database_Creation_Local.sql`
4. **Ejecutar el script completo**

### 3.3 Verificación PostgreSQL

Ejecutar las siguientes consultas:

```sql
-- Verificar base de datos creada
\l globaltech_logistics_postgresql

-- Conectarse a la base de datos
\c globaltech_logistics_postgresql

-- Verificar tablespaces
SELECT spcname, spclocation FROM pg_tablespace WHERE spcname LIKE 'ts_%';

-- Verificar esquemas
SELECT schema_name FROM information_schema.schemata 
WHERE schema_name IN ('catalog', 'inventory', 'movements', 'historical', 'audit');
```

---

## Paso 4: Validación del Sistema

### 4.1 Pruebas en SQL Server

```sql
USE GlobalTechLogistics_SQLSERVER;

-- Consulta de prueba
SELECT 
    v.NumeroFactura,
    c.RazonSocial,
    v.Total,
    v.FechaVenta
FROM Ventas v
INNER JOIN Clientes c ON v.ClienteID = c.ClienteID
ORDER BY v.FechaVenta DESC;
```

### 4.2 Pruebas en PostgreSQL

```sql
-- Consulta de inventario
SELECT 
    p.nombre,
    s.nombre AS sucursal,
    ia.cantidad_disponible,
    ia.stock_minimo
FROM inventory.inventario_actual ia
JOIN catalog.productos p ON ia.producto_id = p.producto_id
JOIN catalog.sucursales s ON ia.sucursal_id = s.sucursal_id;
```

---

## Paso 5: Configuraciones Adicionales

### 5.1 Configuración de Conexiones

**SQL Server:**
- Servidor: `localhost` o `(local)`
- Base de datos: `GlobalTechLogistics_SQLSERVER`
- Autenticación: Windows o SQL Server

**PostgreSQL:**
- Servidor: `localhost`
- Puerto: `5432`
- Base de datos: `globaltech_logistics_postgresql`
- Usuario: `postgres`

### 5.2 Configuraciones de Rendimiento

**SQL Server (Opcional):**
```sql
-- Configurar para desarrollo
ALTER DATABASE GlobalTechLogistics_SQLSERVER SET AUTO_UPDATE_STATISTICS_ASYNC ON;
ALTER DATABASE GlobalTechLogistics_SQLSERVER SET PARAMETERIZATION FORCED;
```

**PostgreSQL (Opcional):**
```sql
-- Configurar para desarrollo
ALTER SYSTEM SET shared_buffers = '256MB';
ALTER SYSTEM SET effective_cache_size = '1GB';
SELECT pg_reload_conf();
```

---

## Solución de Problemas Comunes

### Error: "No se puede crear el directorio"
**Solución**: Ejecutar PowerShell como Administrador

### Error: "Acceso denegado al crear tablespace"
**Solución**: Verificar permisos del usuario postgres en los directorios

### Error: "La base de datos ya existe"
**Solución**: 
```sql
-- SQL Server
DROP DATABASE IF EXISTS GlobalTechLogistics_SQLSERVER;

-- PostgreSQL
DROP DATABASE IF EXISTS globaltech_logistics_postgresql;
```

### Error: "No se puede conectar a SQL Server"
**Solución**: 
1. Verificar que el servicio SQL Server esté ejecutándose
2. Habilitar TCP/IP en SQL Server Configuration Manager
3. Verificar firewall de Windows

---

## Archivos del Proyecto

1. **`00_Instrucciones_Instalacion.md`** - Este archivo
2. **`01_SQLServer_Database_Creation_Local.sql`** - Script de SQL Server
3. **`02_PostgreSQL_Database_Creation_Local.sql`** - Script de PostgreSQL
4. **`03_Documentacion_Tecnica.md`** - Documentación técnica completa
5. **`README.md`** - Guía general del proyecto

---

## Notas Importantes

- ✅ **Esta es una implementación académica** que simula la separación de discos
- ✅ **En producción**, los directorios apuntarían a discos físicos diferentes
- ✅ **Los scripts incluyen datos de prueba** para validar el funcionamiento
- ✅ **La documentación técnica** explica todas las decisiones de diseño
- ✅ **Los tablespaces y filegroups** están optimizados según el tipo de datos

---

## Contacto y Soporte

Para dudas sobre la implementación:
1. Revisar la documentación técnica (`03_Documentacion_Tecnica.md`)
2. Verificar los logs de instalación
3. Consultar la sección de solución de problemas

**¡Instalación completada exitosamente!** 🎉