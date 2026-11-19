/// Lado hacia el que se ha inclinado el móvil.
enum Inclinacion { ninguna, izquierda, derecha }

/// Detecta inclinaciones a izquierda o derecha con el eje x del
/// acelerómetro (con gravedad).
///
/// Con el móvil en vertical u horizontal sobre la mesa, x ≈ 0. Al bajar el
/// borde izquierdo, la gravedad se reparte en el eje x y este se acerca a
/// +9,8 m/s²; al bajar el derecho, a -9,8 m/s².
///
/// Para que una inclinación mantenida no cuente varias veces, después de
/// detectar una hay que volver a la posición neutra y esperar la pausa.
class DetectorInclinacion {
  DetectorInclinacion({
    this.umbral = 6,
    this.neutro = 3,
    this.pausa = const Duration(milliseconds: 800),
  }) : assert(neutro < umbral);

  /// |x| (m/s²) a partir del que se considera inclinado (≈ 38°).
  final double umbral;

  /// |x| por debajo del que el móvil vuelve a estar recto.
  final double neutro;

  /// Tiempo mínimo entre dos inclinaciones.
  final Duration pausa;

  bool _armado = true;
  DateTime? _ultima;

  Inclinacion procesar(double x, DateTime instante) {
    if (x.abs() < neutro) {
      _armado = true;
      return Inclinacion.ninguna;
    }
    if (!_armado) return Inclinacion.ninguna;

    final ultima = _ultima;
    if (ultima != null && instante.difference(ultima) < pausa) {
      return Inclinacion.ninguna;
    }
    if (x.abs() < umbral) return Inclinacion.ninguna;

    _armado = false;
    _ultima = instante;
    return x > 0 ? Inclinacion.izquierda : Inclinacion.derecha;
  }
}
