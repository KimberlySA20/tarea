# Sistema Integrado de Gestión de Inventarios y Ventas Multiplataforma

## GlobalTech Logistics - Implementación de Bases de Datos
## 🎓 VERSIÓN ACADÉMICA - REFERENCIA PARA UN SOLO DISCO

### 📋 Descripción del Proyecto

Este proyecto implementa un sistema distribuido de gestión de inventarios y ventas que utiliza dos bases de datos complementarias. **Esta implementación está adaptada para funcionar en un entorno académico con un solo disco físico**, simulando la separación lógica entre diferentes tipos de almacenamiento (SSD NVMe y SSD Estándar) mediante directorios y configuraciones específicas.

**NOTA IMPORTANTE**: En un entorno de producción real, estos componentes se distribuirían en discos físicos separados para optimizar el rendimiento.

### 🏗️ Arquitectura del Sistema

- **SQL Server**: Maneja información transaccional de ventas, facturación y clientes
- **PostgreSQL**: Mantiene el inventario maestro, historial de movimientos y catálogos compartidos
- **Optimización de Almacenamiento**: Distribución inteligente entre SSD NVMe (alto rendimiento) y SSD Estándar (mayor capacidad)

### 📁 Estructura de Archivos

```
Tarea1/
├── 00_Instrucciones_Instalacion.md       # Guía paso a paso de instalación
├── 01_SQLServer_Database_Creation_Local.sql  # Script SQL Server (adaptado)
├── 02_PostgreSQL_Database_Creation_Local.sql # Script PostgreSQL (adaptado)
├── 03_Documentacion_Tecnica.md          # Documentación técnica completa
└── README.md                             # Este archivo
```

### 🚀 Guía de Instalación

#### Prerrequisitos

1. **SQL Server 2019 o superior**
   - Instancia configurada y funcionando
   - Permisos de administrador (sysadmin)
   - Discos configurados:
     - `D:\SSD_NVMe\` (SSD de alto rendimiento)
     - `E:\SSD_Standard\` (SSD estándar)

2. **PostgreSQL 13 o superior**
   - Instancia configurada y funcionando
   - Permisos de superusuario
   - Directorios configurados:
     - `/var/lib/postgresql/ssd_nvme/`
     - `/var/lib/postgresql/ssd_standard/`

#### Paso 1: Preparar el Entorno (Simulado)

**Para SQL Server:**
```powershell
# Crear directorios simulados en Windows
New-Item -ItemType Directory -Path "C:\DB_Simulation\SSD_NVMe" -Force
New-Item -ItemType Directory -Path "C:\DB_Simulation\SSD_Standard" -Force

# Asignar permisos al servicio SQL Server
icacls "C:\DB_Simulation\SSD_NVMe" /grant "NT Service\MSSQLSERVER:(OI)(CI)F"
icacls "C:\DB_Simulation\SSD_Standard" /grant "NT Service\MSSQLSERVER:(OI)(CI)F"
```

**Para PostgreSQL:**
```bash
# Crear directorios simulados
sudo mkdir -p /var/lib/postgresql/simulation/ssd_nvme/{critical,indexes,transactional,inventory_master}
sudo mkdir -p /var/lib/postgresql/simulation/ssd_standard/{historical,logs,archive}

# Asignar permisos al usuario postgres
sudo chown -R postgres:postgres /var/lib/postgresql/simulation/
sudo chmod 700 /var/lib/postgresql/simulation/ssd_nvme/*
sudo chmod 700 /var/lib/postgresql/simulation/ssd_standard/*
```

**NOTA**: Esta configuración simula la separación física mediante directorios en el mismo disco.

#### Paso 2: Ejecutar Scripts de Creación

**1. SQL Server:**
```sql
-- Conectar a SQL Server Management Studio o sqlcmd
-- Ejecutar el archivo adaptado:
sqlcmd -S localhost -i "01_SQLServer_Database_Creation_Local.sql"

-- O ejecutar desde SSMS:
-- Abrir archivo > 01_SQLServer_Database_Creation_Local.sql > Ejecutar
```

**2. PostgreSQL:**
```bash
# Conectar como superusuario postgres
psql -U postgres

# Ejecutar el script adaptado:
\i 02_PostgreSQL_Database_Creation_Local.sql

# O desde línea de comandos:
psql -U postgres -f "02_PostgreSQL_Database_Creation_Local.sql"
```

📖 **Para instrucciones detalladas paso a paso, consultar**: `00_Instrucciones_Instalacion.md`

#### Paso 3: Verificación de la Instalación

```sql
-- Las configuraciones adicionales están incluidas en los scripts principales
-- No se requieren pasos adicionales para la versión académica
```

#### Paso 4: Verificación de la Instalación

**SQL Server - Verificar grupos de archivos:**
```sql
USE GlobalTechLogistics_SQLSERVER;
SELECT name, physical_name, size/128 AS 'Size_MB' 
FROM sys.database_files;
```

**PostgreSQL - Verificar tablespaces:**
```sql
\c globaltech_logistics_postgresql
SELECT spcname, pg_tablespace_location(oid) FROM pg_tablespace WHERE spcname LIKE 'ts_%';
```

### 📊 Estructura de Datos

#### SQL Server - Grupos de Archivos

| Grupo | Ubicación | Contenido | Justificación |
|-------|-----------|-----------|---------------|
| PRIMARY | SSD NVMe | Catálogos maestros | Consultas frecuentes |
| TRANSACTIONAL | SSD NVMe | Ventas activas | Operaciones críticas |
| INDEXES | SSD NVMe | Índices críticos | Búsquedas rápidas |
| HISTORICAL | SSD Estándar | Datos históricos | Almacenamiento masivo |
| ARCHIVE | SSD Estándar | Archivos largo plazo | Costo-efectivo |

#### PostgreSQL - Tablespaces

| Tablespace | Ubicación | Contenido | random_page_cost |
|------------|-----------|-----------|------------------|
| ts_critical | SSD NVMe | Catálogos | 1.0 |
| ts_inventory_master | SSD NVMe | Inventario actual | 1.0 |
| ts_transactional | SSD NVMe | Movimientos activos | 1.0 |
| ts_indexes | SSD NVMe | Índices críticos | 1.0 |
| ts_historical | SSD Estándar | Datos históricos | 2.0 |
| ts_logs | SSD Estándar | Auditoría | 2.0 |
| ts_archive | SSD Estándar | Archivos | 2.5 |

### 🔧 Configuraciones de Rendimiento

#### SQL Server
- **Recovery Model**: FULL para integridad transaccional
- **Auto Close**: OFF para evitar overhead
- **Auto Shrink**: OFF para prevenir fragmentación
- **Page Verify**: CHECKSUM para detección de corrupción

#### PostgreSQL
- **Particionamiento**: Por año para tablas históricas
- **Autovacuum**: Configurado según criticidad de tablas
- **Estadísticas extendidas**: Para optimización de consultas
- **Triggers de auditoría**: Para seguimiento de cambios

### 📈 Proyecciones de Crecimiento

#### Ventas (10% mensual)
- **Año 1**: Crecimiento 3.14x
- **Datos transaccionales**: 1GB → 3.14GB
- **Revisión recomendada**: Cada 6 meses

#### Inventario (Alto crecimiento histórico)
- **Movimientos diarios**: 1,000-5,000 registros
- **Retención 10 años**: 18-36 millones de registros
- **Estrategia**: Particionamiento anual

### 🛠️ Mantenimiento

#### Rutinas Recomendadas

**Diarias:**
- Backup diferencial (SQL Server)
- Backup completo (PostgreSQL)
- Monitoreo de espacio en disco

**Semanales:**
- Reorganización de índices críticos
- Backup completo (SQL Server)
- Análisis de fragmentación

**Mensuales:**
- REINDEX en PostgreSQL
- Revisión de crecimiento de archivos
- Análisis de rendimiento

**Trimestrales:**
- Optimización de particiones
- Revisión de configuraciones
- Pruebas de recuperación

### 🚨 Monitoreo y Alertas

#### KPIs Críticos
- **Tiempo de respuesta**: < 100ms para consultas críticas
- **Espacio libre**: Mínimo 20% en ubicaciones críticas
- **Fragmentación**: < 10% en índices críticos
- **IOPS**: Monitoreo continuo vs. capacidad

#### Alertas Configuradas
- Espacio en disco < 15%
- Tiempo de respuesta > 500ms
- Bloqueos > 30 segundos
- Fallos de backup

### 🔒 Seguridad

#### Roles y Permisos
- **VentasRole**: Acceso a transacciones de ventas
- **InventarioRole**: Gestión de inventarios
- **ReportesRole**: Consultas de solo lectura
- **AdminRole**: Administración completa

#### Auditoría
- Triggers automáticos para cambios críticos
- Logs centralizados para correlación
- Retención de auditoría por 7 años

### 🔄 Integración Futura

#### Preparación para Federación
- Esquemas compatibles entre sistemas
- Claves primarias no conflictivas
- Timestamps sincronizados
- Campos de metadatos para replicación

#### Herramientas de Replicación
- **SQL Server Integration Services (SSIS)**
- **PostgreSQL Logical Replication**
- **Triggers de sincronización**

### 📞 Soporte y Contacto

**Equipo de Desarrollo:**
- Arquitectura de Datos: arquitectura@globaltech.com
- Administración BD: dba@globaltech.com
- Soporte Técnico: soporte@globaltech.com

**Documentación Adicional:**
- Ver archivo `03_Documentacion_Tecnica.md` para detalles completos
- Diagramas de arquitectura en carpeta `/docs/`
- Procedimientos de emergencia en `/docs/emergency/`

### 📝 Notas Importantes

1. **Backup antes de implementar**: Siempre respaldar datos existentes
2. **Pruebas en desarrollo**: Validar scripts en ambiente de pruebas
3. **Monitoreo post-implementación**: Supervisar rendimiento las primeras 48 horas
4. **Capacitación del equipo**: Entrenar administradores en nuevas estructuras
5. **Documentar cambios**: Mantener registro de modificaciones

### 🎓 Beneficios Académicos y de Aprendizaje

- **Comprensión**: Diseño completo de arquitectura multi-base de datos
- **Práctica**: Implementación de filegroups y tablespaces optimizados
- **Análisis**: Justificación técnica de decisiones de diseño
- **Escalabilidad**: Modelo teórico para crecimiento empresarial
- **Documentación**: Ejemplo completo de documentación técnica profesional

### 🚀 Aplicación en Entorno Real

Esta implementación académica puede adaptarse a producción:
- Cambiar rutas simuladas por discos físicos reales
- Ajustar tamaños según hardware disponible
- Implementar configuraciones de alta disponibilidad
- Configurar respaldos y monitoreo empresarial

---

**Versión**: 1.0  
**Fecha**: Diciembre 2024  
**Autor**: Equipo de Arquitectura GlobalTech Logistics