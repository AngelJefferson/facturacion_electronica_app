// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../network/api_exceptions.dart';

class LocationUtils {
  /// Obtiene la ubicación real pidiendo permisos en tiempo de ejecución.
  static Future<Position> current() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw ApiException('Activa el GPS del dispositivo para continuar.');
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p == LocationPermission.denied) {
      throw ApiException(
          'Permiso de ubicación denegado. La ubicación es obligatoria para facturar.');
    }
    if (p == LocationPermission.deniedForever) {
      throw ApiException(
          'Permiso de ubicación bloqueado. Habilítalo en los Ajustes de la app.');
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on TimeoutException {
      throw ApiException('No se pudo obtener la ubicación a tiempo. Intenta de nuevo.');
    }
  }
}
