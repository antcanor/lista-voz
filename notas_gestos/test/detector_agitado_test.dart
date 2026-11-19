import 'package:flutter_test/flutter_test.dart';
import 'package:notas_gestos/detector_agitado.dart';

void main() {
  final t0 = DateTime(2026, 11, 19, 10);

  group('DetectorAgitado', () {
    test('en reposo no detecta nada', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(0, 0, 0, t0), isFalse);
      expect(detector.procesar(0.3, -0.2, 0.1, t0), isFalse);
    });

    test('detecta una sacudida por encima del umbral', () {
      final detector = DetectorAgitado();
      // √(12² + 9² + 0²) = 15 → no supera el umbral.
      expect(detector.procesar(12, 9, 0, t0), isFalse);
      // √(12² + 12² + 0²) ≈ 16,97 → sacudida.
      expect(detector.procesar(12, 12, 0, t0), isTrue);
    });

    test('ignora una segunda sacudida dentro de la pausa', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(20, 0, 0, t0), isTrue);
      expect(
        detector.procesar(20, 0, 0, t0.add(const Duration(milliseconds: 200))),
        isFalse,
      );
      expect(
        detector.procesar(0, 25, 0, t0.add(const Duration(milliseconds: 999))),
        isFalse,
      );
    });

    test('detecta otra sacudida pasada la pausa', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(20, 0, 0, t0), isTrue);
      expect(
        detector.procesar(20, 0, 0, t0.add(const Duration(seconds: 1))),
        isTrue,
      );
    });

    test('respeta un umbral y una pausa personalizados', () {
      final detector = DetectorAgitado(
        umbral: 25,
        pausa: const Duration(milliseconds: 500),
      );
      expect(detector.procesar(20, 0, 0, t0), isFalse);
      expect(detector.procesar(30, 0, 0, t0), isTrue);
      expect(
        detector.procesar(30, 0, 0, t0.add(const Duration(milliseconds: 600))),
        isTrue,
      );
    });

    test('reiniciar olvida la pausa', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(20, 0, 0, t0), isTrue);
      detector.reiniciar();
      expect(detector.procesar(20, 0, 0, t0), isTrue);
    });
  });
}
