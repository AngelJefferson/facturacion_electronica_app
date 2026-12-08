# Facturación Electrónica (DGII TesteCF) — Flutter

Este zip contiene `lib/`, `assets/` y `pubspec.yaml`. Para compilar:

```bash
flutter create --platforms=android --project-name facturacion_electronica_app .
python tools/patch_android.py      # permisos (internet, GPS, cámara) + minSdk 23
flutter pub get
flutter run                        # o: flutter build apk
```

(`flutter create .` no sobrescribe `lib/` ni `pubspec.yaml`; si te pregunta, conserva los tuyos.
Si lo hiciste en otra carpeta, copia aquí `lib/`, `assets/` y `pubspec.yaml`.)

## Configuración
- `lib/core/config/app_config.dart`: `baseUrl` y **`matriculaCapitan`** (cámbiala por tu matrícula).

## Notas
- Authorization se envía SIN "Bearer": matrícula en endpoints públicos, token guardado en el resto.
- 401 -> borra sesión y vuelve al Login. 429 -> diálogo con segundos a esperar, sin reintentos automáticos.
- Polling del estado de factura cada 3 s hasta `es_final: true`; el Timer se cancela en `dispose()`.
- Imágenes: se comprimen a JPEG por debajo de 6 MB antes de subir (multipart).
- Los multipart se envían sin `contentType` explícito (por compatibilidad entre versiones de Dio);
  si el API rechaza el tipo, añade `contentType` al `MultipartFile.fromBytes`.
- Los formatos exactos de algunos catálogos/borradores/foro no estaban en el spec; el parseo es defensivo
  (busca la primera lista en la respuesta). Ajusta las claves si tu API difiere.
- Si una versión de paquete cambia su API al hacer `pub get`, ajusta el caret en `pubspec.yaml`.
