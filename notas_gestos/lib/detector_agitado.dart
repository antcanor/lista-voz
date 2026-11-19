import 'dart:math';

/// Detecta sacudidas a partir de las lecturas del acelerómetro.
///
/// Es Dart puro: recibe el instante de cada lectura como parámetro para
/// poder probar la pausa sin esperar de verdad.
class DetectorAgitado {
  DetectorAgitado({
    this.umbral = 15,
    this.pausa = const Duration(seconds: 1),
  });

  /// Aceleración mínima (m/s²) que cuenta como sacudida.
  final double umbral;

  /// Tiempo tras una sacudida durante el que se ignoran las lecturas.
  final Duration pausa;

  DateTime? _ultimaSacudida;

  /// Devuelve `true` si la lectura supera el umbral y no estamos en pausa.
  bool procesar(double x, double y, double z, DateTime instante) {
    final ultima = _ultimaSacudida;
    if (ultima != null && instante.difference(ultima) < pausa) return false;

    final modulo = sqrt(x * x + y * y + z * z);
    if (modulo <= umbral) return false;

    _ultimaSacudida = instante;
    return true;
  }

  /// Olvida la última sacudida (por ejemplo, al volver a activar el gesto).
  void reiniciar() => _ultimaSacudida = null;
}
