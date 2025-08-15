# Sistema Integrado de Gestión de Inventarios y Ventas Multiplataforma
## Documentación Técnica de Diseño de Bases de Datos
## VERSIÓN ADAPTADA PARA REFERENCIA ACADÉMICA

**Empresa:** GlobalTech Logistics  
**Fecha:** Diciembre 2024  
**Versión:** 1.0

---

## 1. Resumen Ejecutivo

Este documento presenta el diseño técnico de un sistema distribuido de gestión de inventarios y ventas que utiliza dos bases de datos complementarias: SQL Server para información transaccional y PostgreSQL para inventario maestro. El diseño está optimizado para dos tipos de almacenamiento (SSD NVMe y SSD Estándar) y considera el crecimiento proyectado de la empresa.

**NOTA IMPORTANTE**: Esta implementación está adaptada para funcionar en un entorno con un solo disco físico, simulando la separación lógica entre diferentes tipos de almacenamiento (SSD NVMe y SSD Estándar) mediante el uso de directorios y configuraciones específicas. En un entorno de producción real, estos componentes se distribuirían en discos físicos separados.

## 2. Arquitectura General del Sistema

### 2.1 Distribución de Responsabilidades

**SQL Server - Sistema Transaccional:**
- Gestión de ventas y facturación
- Información de clientes
- Procesamiento de pagos
- Auditoría de transacciones comerciales

**PostgreSQL - Sistema de Inventarios:**
- Inventario maestro centralizado
- Historial de movimientos de productos
- Catálogos compartidos entre sucursales
- Control de lotes y series
- Órdenes de compra y reabastecimiento

### 2.2 Infraestructura de Almacenamiento

**SSD NVMe Simulado (Alto Rendimiento):**
- Ubicación: `C:\DB_Simulation\SSD_NVMe\`
- Simulación de: Menor latencia (< 0.1ms)
- Simulación de: Alto IOPS (> 100,000)
- Menor capacidad
- Mayor costo por GB

**SSD Estándar Simulado:**
- Ubicación: `C:\DB_Simulation\SSD_Standard\`
- Mayor capacidad
- Menor costo por GB
- Simulación de: Rendimiento moderado (IOPS: 10,000-50,000)
- Simulación de: Latencia moderada (0.5-2ms)

**NOTA**: En esta implementación académica, la separación es lógica mediante directorios. En producción, estos directorios apuntarían a discos físicos diferentes.

---

## 3. Diseño de SQL Server

### 3.1 Estrategia de Grupos de Archivos

#### 3.1.1 Grupo PRIMARY (SSD NVMe Simulado)
**Ubicación:** `C:\DB_Simulation\SSD_NVMe\`  
**Tamaño Inicial:** 500MB  
**Crecimiento:** 100MB  
**Contenido:** Catálogos maestros y configuración del sistema

**Justificación:**
- Contiene tablas de consulta frecuente (Productos, Clientes)
- Requiere acceso rápido para operaciones OLTP
- Tamaño controlado debido a la naturaleza estática de los catálogos

#### 3.1.2 Grupo TRANSACTIONAL (SSD NVMe Simulado)
**Ubicación:** `C:\DB_Simulation\SSD_NVMe\`  
**Tamaño Inicial:** 1GB  
**Crecimiento:** 200MB  
**Contenido:** Ventas activas, detalles de ventas, pagos

**Justificación:**
- Datos críticos para operaciones en tiempo real
- Alto volumen de transacciones concurrentes
- Requiere máximo rendimiento para evitar bloqueos
- Crecimiento del 10% mensual requiere expansión controlada

#### 3.1.3 Grupo INDEXES (SSD NVMe Simulado)
**Ubicación:** `C:\DB_Simulation\SSD_NVMe\`  
**Tamaño Inicial:** 800MB  
**Crecimiento:** 150MB  
**Contenido:** Índices críticos para consultas frecuentes

**Justificación:**
- Separación física mejora el rendimiento de consultas
- Índices en SSD NVMe reducen tiempo de búsqueda
- Facilita el mantenimiento independiente

#### 3.1.4 Grupo HISTORICAL (SSD Estándar Simulado)
**Ubicación:** `C:\DB_Simulation\SSD_Standard\`  
**Tamaño Inicial:** 4GB (2 archivos de 2GB)  
**Crecimiento:** 500MB por archivo  
**Contenido:** Datos históricos de ventas, auditoría

**Justificación:**
- Datos de consulta menos frecuente
- Crecimiento alto por retención de 10 años
- Múltiples archivos permiten paralelismo en I/O
- SSD Estándar ofrece mejor relación costo-capacidad

#### 3.1.5 Grupo ARCHIVE (SSD Estándar Simulado)
**Ubicación:** `C:\DB_Simulation\SSD_Standard\`  
**Tamaño Inicial:** 1GB  
**Crecimiento:** 250MB  
**Contenido:** Archivos comprimidos de largo plazo

**Justificación:**
- Datos de acceso esporádico
- Optimizado para almacenamiento a largo plazo
- Menor costo de almacenamiento

### 3.2 Configuración de Archivos de Log

**Log Principal (SSD NVMe Simulado):**
- Ubicación: `C:\DB_Simulation\SSD_NVMe\`
- Tamaño: 1GB inicial
- Crecimiento: 200MB
- Justificación: Transacciones críticas requieren escritura rápida simulada

**Log Secundario (SSD Estándar Simulado):**
- Ubicación: `C:\DB_Simulation\SSD_Standard\`
- Tamaño: 500MB inicial
- Crecimiento: 100MB
- Justificación: Respaldo y operaciones de menor prioridad

### 3.3 Configuraciones de Rendimiento

- **RECOVERY FULL:** Para garantizar integridad transaccional
- **AUTO_CLOSE OFF:** Evita overhead de apertura/cierre
- **AUTO_SHRINK OFF:** Previene fragmentación
- **PAGE_VERIFY CHECKSUM:** Detección de corrupción

---

## 4. Diseño de PostgreSQL

### 4.1 Estrategia de Tablespaces

#### 4.1.1 ts_critical (SSD NVMe Simulado)
**Ubicación:** `C:\PostgreSQL_Simulation\nvme_ssd\critical`  
**Configuración:** `random_page_cost = 1.0`  
**Contenido:** Catálogos maestros (productos, sucursales, proveedores)

**Justificación:**
- Datos de referencia consultados constantemente
- Configuración optimizada para SSD (random_page_cost bajo)
- Base para todas las operaciones del sistema

#### 4.1.2 ts_inventory_master (SSD NVMe Simulado)
**Ubicación:** `C:\PostgreSQL_Simulation\nvme_ssd\inventory_master`  
**Configuración:** `random_page_cost = 1.0`  
**Contenido:** Inventario actual, lotes y series

**Justificación:**
- Datos críticos para operaciones de inventario
- Actualizaciones frecuentes requieren alto rendimiento
- Control en tiempo real de stock

#### 4.1.3 ts_transactional (SSD NVMe Simulado)
**Ubicación:** `C:\PostgreSQL_Simulation\nvme_ssd\transactional`  
**Configuración:** `random_page_cost = 1.0`  
**Contenido:** Movimientos activos, órdenes de compra

**Justificación:**
- Transacciones en tiempo real
- Alto volumen de inserts/updates
- Requiere consistencia inmediata

#### 4.1.4 ts_indexes (SSD NVMe Simulado)
**Ubicación:** `C:\PostgreSQL_Simulation\nvme_ssd\indexes`  
**Configuración:** `random_page_cost = 1.0`  
**Contenido:** Índices críticos para consultas frecuentes

**Justificación:**
- Separación física mejora rendimiento
- Índices en SSD NVMe aceleran búsquedas
- Facilita mantenimiento independiente

#### 4.1.5 ts_historical (SSD Estándar Simulado)
**Ubicación:** `C:\PostgreSQL_Simulation\standard_ssd\historical`  
**Configuración:** `random_page_cost = 2.0`  
**Contenido:** Datos históricos particionados por año

**Justificación:**
- Datos de consulta menos frecuente
- Particionamiento por año optimiza consultas temporales
- SSD Estándar adecuado para acceso secuencial

#### 4.1.6 ts_logs (SSD Estándar Simulado)
**Ubicación:** `C:\PostgreSQL_Simulation\standard_ssd\logs`  
**Configuración:** `random_page_cost = 2.0`  
**Contenido:** Auditoría y logs del sistema

**Justificación:**
- Escritura secuencial predominante
- Consultas de auditoría menos críticas
- Retención a largo plazo

#### 4.1.7 ts_archive (SSD Estándar Simulado)
**Ubicación:** `C:\PostgreSQL_Simulation\standard_ssd\archive`  
**Configuración:** `random_page_cost = 2.5`  
**Contenido:** Archivos de largo plazo

**Justificación:**
- Acceso esporádico
- Optimizado para almacenamiento masivo
- Menor costo por GB

### 4.2 Estrategia de Particionamiento

#### 4.2.1 Particionamiento Temporal
- **Movimientos Históricos:** Particionado por año
- **Inventario Histórico:** Particionado por año
- **Beneficios:**
  - Mejora rendimiento de consultas temporales
  - Facilita mantenimiento (eliminación de particiones antiguas)
  - Optimiza backup/restore por períodos

### 4.3 Optimizaciones de Rendimiento

#### 4.3.1 Configuración de Autovacuum
```sql
-- Tablas críticas: limpieza más frecuente
autovacuum_vacuum_scale_factor = 0.1
autovacuum_analyze_scale_factor = 0.05

-- Tablas transaccionales: balance entre rendimiento y recursos
autovacuum_vacuum_scale_factor = 0.2
autovacuum_analyze_scale_factor = 0.1
```

#### 4.3.2 Estadísticas Extendidas
- Correlaciones entre producto_id y sucursal_id
- Patrones de tipo_movimiento y fecha_movimiento
- Mejora la precisión del optimizador de consultas

---

## 5. Análisis de Crecimiento y Dimensionamiento

### 5.1 Proyecciones de Crecimiento

#### 5.1.1 SQL Server
**Ventas (10% mensual):**
- Año 1: ~3.14x crecimiento
- Datos transaccionales: 1GB → 3.14GB
- Históricos: Crecimiento lineal por retención

**Dimensionamiento recomendado:**
- Grupo TRANSACTIONAL: Revisar cada 6 meses
- Grupo HISTORICAL: Expansión automática con monitoreo
- Logs: Configurar backup frecuente para controlar tamaño

#### 5.1.2 PostgreSQL
**Inventario (Alto crecimiento histórico):**
- Movimientos diarios: ~1000-5000 registros/día
- Retención 10 años: ~18-36 millones de registros
- Particionamiento anual facilita gestión

**Dimensionamiento recomendado:**
- ts_inventory_master: Crecimiento moderado, monitoreo mensual
- ts_historical: Crecimiento alto, particiones anuales
- ts_transactional: Limpieza periódica de datos procesados

### 5.2 Estrategias de Mantenimiento

#### 5.2.1 SQL Server
- **Reorganización de índices:** Semanal para grupos críticos
- **Actualización de estadísticas:** Automática con umbral 10%
- **Backup diferencial:** Diario para grupos transaccionales
- **Backup completo:** Semanal para todos los grupos

#### 5.2.2 PostgreSQL
- **VACUUM:** Automático con configuración optimizada
- **REINDEX:** Mensual para índices críticos
- **Análisis de particiones:** Trimestral para optimización
- **Backup:** pg_dump diario con compresión

---

## 6. Consideraciones de Seguridad

### 6.1 Separación de Datos
- Datos transaccionales y de inventario en sistemas separados
- Reduce superficie de ataque
- Permite políticas de seguridad diferenciadas

### 6.2 Auditoría
- **SQL Server:** Auditoría nativa para transacciones financieras
- **PostgreSQL:** Triggers personalizados para cambios de inventario
- Logs centralizados para correlación de eventos

### 6.3 Backup y Recuperación
- **RTO (Recovery Time Objective):** < 4 horas
- **RPO (Recovery Point Objective):** < 15 minutos
- Backups en ubicaciones físicas separadas

---

## 7. Integración Futura

### 7.1 Preparación para Federación
- Esquemas compatibles entre sistemas
- Claves primarias no conflictivas
- Timestamps sincronizados

### 7.2 Replicación
- **SQL Server → PostgreSQL:** Datos de productos para inventario
- **PostgreSQL → SQL Server:** Disponibilidad para ventas
- Herramientas: SQL Server Integration Services, PostgreSQL logical replication

---

## 8. Monitoreo y Métricas

### 8.1 KPIs de Rendimiento
- **Tiempo de respuesta promedio:** < 100ms para consultas críticas
- **IOPS por disco:** Monitoreo continuo vs. capacidad
- **Fragmentación de índices:** < 10% para índices críticos
- **Espacio libre:** Mínimo 20% en tablespaces críticos

### 8.2 Alertas Críticas
- Espacio en disco < 15%
- Tiempo de respuesta > 500ms
- Bloqueos > 30 segundos
- Fallos de backup

---

## 9. Conclusiones y Recomendaciones

### 9.1 Beneficios del Diseño
1. **Optimización de costos:** Uso eficiente de SSD NVMe para datos críticos
2. **Escalabilidad:** Crecimiento controlado con particionamiento
3. **Rendimiento:** Separación física optimiza I/O
4. **Mantenibilidad:** Grupos/tablespaces facilitan administración
5. **Preparación futura:** Diseño compatible para integración

### 9.2 Riesgos Identificados
1. **Complejidad:** Múltiples ubicaciones requieren administración experta
2. **Dependencias:** Fallo de SSD NVMe afecta operaciones críticas
3. **Sincronización:** Datos distribuidos requieren coordinación

### 9.3 Recomendaciones de Implementación
1. **Fase 1:** Implementar SQL Server con grupos básicos
2. **Fase 2:** Implementar PostgreSQL con tablespaces críticos
3. **Fase 3:** Configurar monitoreo y alertas
4. **Fase 4:** Implementar procedimientos de backup/restore
5. **Fase 5:** Preparar integración entre sistemas

### 9.4 Próximos Pasos
1. Validar scripts en ambiente de desarrollo
2. Realizar pruebas de carga
3. Configurar herramientas de monitoreo
4. Capacitar equipo de administración
5. Planificar migración de datos existentes

---

**Documento preparado por:** Equipo de Arquitectura de Datos  
**Revisado por:** Gerencia de TI  
**Aprobado por:** Dirección Técnica