<div align="center">

# 📱 Sistema Móvil de Facturación Electrónica (e-CF · DGII TesteCF)

**Aplicación móvil nativa para Android desarrollada en Flutter (Dart) para la emisión, gestión, validación y trazabilidad geolocalizada de Comprobantes Fiscales Electrónicos.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev/)
[![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)](https://www.android.com/)
[![API](https://img.shields.io/badge/API-DGII%20TesteCF-FF6F00)](#)
[![ITLA](https://img.shields.io/badge/ITLA-Desarrollo%20de%20Aplicaciones%20M%C3%B3viles-1B365D)](#)

</div>

---

## 📋 Descripción General

Este proyecto constituye el entregable final de la asignatura **Desarrollo de Aplicaciones Móviles** en el **Instituto Tecnológico de las Américas (ITLA)**. La aplicación permite operar un flujo completo de facturación electrónica conectado en tiempo real con el ambiente de certificación de la Dirección General de Impuestos Internos (**DGII TesteCF**) a través de la API REST del curso (`https://factura.ia3x.com/apix`).

Cada operación realizada desde el dispositivo queda auditada mediante la matrícula del capitán del equipo, garantizando trazabilidad completa de peticiones, generación de XML firmado, representación impresa en PDF con código QR de verificación y geolocalización obligatoria por cada comprobante emitido.

---

## ✨ Módulos y Funcionalidades

### 🔐 1. Autenticación, Seguridad y Gestión de Sesión
- **Registro e Inicio de Sesión:** Creación de cuentas vinculadas a la matrícula del equipo y autenticación mediante tokens de sesión persistentes.
- **Persistencia Segura:** Almacenamiento cifrado local de credenciales de sesión para evitar inicios de sesión repetitivos al cerrar o reiniciar la aplicación.
- **Recuperación y Cambio de Clave:** Generación de contraseña temporal (`POST /auth/reset`) con flujo forzado de actualización (`debe_cambiar_clave: true`) bloqueando el retroceso hasta establecer una nueva clave.
- **Expiración Automática (`HTTP 401`):** Interceptor global que detecta tokens invalidados o expirados, limpia el almacenamiento local y redirige automáticamente a la pantalla de inicio de sesión.

### 👥 2. Catálogo de Clientes y Consulta DGII
- **Gestión CRUD Completa:** Creación, lectura con paginación infinita, búsqueda en tiempo real, edición parcial y eliminación de clientes.
- **Autocompletado Oficial con RNC/Cédula:** Consulta directa en línea (`GET /rnc/{rnc}`) para extraer razón social, nombre comercial y estado del contribuyente sin digitación manual.

### 📦 3. Catálogo de Productos y Servicios
- **Administración de Ítems:** Soporte diferenciado entre bienes (`producto`) y prestaciones (`servicio`).
- **Configuración Tributaria:** Manejo de tasas de ITBIS (`18%`, `16%` y `0% Exento`), unidades de medida, categorías y filtros dinámicos.

### 🧾 4. Emisión de Comprobantes Fiscales Electrónicos (e-CF)
- **Tipos de Comprobantes Soportados:**
  - **e-CF 31:** Factura de Crédito Fiscal (validación obligatoria de RNC y razón social del receptor).
  - **e-CF 32:** Factura de Consumo (con soporte para resumen RFCE en montos menores a RD$250,000).
  - **e-CF 44 y 45:** Regímenes Especiales (Zona Franca / Exento) y Gubernamental.
- **Cálculo Previo en Vivo:** Validación tributaria y desglose de subtotales, descuentos e ITBIS mediante `POST /facturas/calcular` antes de consumir secuencias NCF.
- **Geolocalización GPS Obligatoria:** Captura de coordenadas reales (`latitud`, `longitud`) del dispositivo móvil en tiempo de ejecución como requisito para la emisión.
- **Seguimiento Asíncrono (Polling DGII):** Consulta automática del `TrackId` cada **3 segundos** (`GET /facturas/{id}/estado`) hasta recibir un estado definitivo (`Aceptado`, `Aceptado con Observaciones` o `Rechazado`), liberando recursos inmediatamente al finalizar o abandonar la vista.

### 📂 5. Gestión de Facturas, PDF, Mapas y Notas Fiscales
- **Historial y Detalle:** Listado paginado con filtros por tipo de comprobante, desglose de líneas, estado DGII y saldo pendiente.
- **Representación Impresa (PDF) y Compartir:** Descarga y visualización directa del PDF oficial con timbre QR, además de generación de enlaces públicos temporales con