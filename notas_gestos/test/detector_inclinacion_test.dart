import 'package:flutter_test/flutter_test.dart';
import 'package:notas_gestos/detector_inclinacion.dart';

void main() {
  final t0 = DateTime(2026, 11, 19, 10);
  Duration ms(int n) => Duration(milliseconds: n);

  group('DetectorInclinacion', () {
    test('con el móvil recto no detecta nada', () {
      final d = DetectorInclinacion();
      expect(d.procesar(0, t0), Inclinacion.ninguna);
      expect(d.procesar(2.5, t0), Inclinacion.ninguna);
      expect(d.procesar(-4, t0), Inclinacion.ninguna);
    });

    test('x positivo es izquierda y x negativo es derecha', () {
      expect(DetectorInclinacion().procesar(7, t0), Inclinacion.izquierda);
      expect(DetectorInclinacion().procesar(-7, t0), Inclinacion.derecha);
    });

    test('una inclinación mantenida solo cuenta una vez', () {
      final d = DetectorInclinacion();
      expect(d.procesar(7, t0), Inclinacion.izquierda);
      expect(d.procesar(8, t0.add(ms(2000))), Inclinacion.ninguna);
      expect(d.procesar(9, t0.add(ms(4000))), Inclinacion.ninguna);
    });

    test('tras volver a la posición neutra y pasar la pausa, detecta otra', () {
      final d = DetectorInclinacion();
      expect(d.procesar(7, t0), Inclinacion.izquierda);
      expect(d.procesar(0, t0.add(ms(300))), Inclinacion.ninguna);
      expect(d.procesar(-7, t0.add(ms(900))), Inclinacion.derecha);
    });

    test('dentro de la pausa no detecta aunque haya vuelto a neutro', () {
      final d = DetectorInclinacion();
      expect(d.procesar(7, t0), Inclinacion.izquierda);
      expect(d.procesar(0, t0.add(ms(100))), Inclinacion.ninguna);
      expect(d.procesar(-7, t0.add(ms(400))), Inclinacion.ninguna);
    });
  });
}
