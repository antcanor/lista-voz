import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notas_gestos/main.dart';

Future<void> anadirNota(WidgetTester tester, String texto) async {
  await tester.enterText(find.byType(TextField), texto);
  await tester.tap(find.byTooltip('Añadir nota'));
  await tester.pump();
}

const _metodos = MethodChannel('dev.fluttercommunity.plus/sensors/method');
const _aceleracion = EventChannel(
  'dev.fluttercommunity.plus/sensors/user_accel',
);

/// Simula el acelerómetro: sin lecturas o, si [hayError], sin sensor.
void simularSensor(WidgetTester tester, {bool hayError = false}) {
  final mensajero = tester.binding.defaultBinaryMessenger;
  mensajero.setMockMethodCallHandler(_metodos, (_) async => null);
  mensajero.setMockStreamHandler(
    _aceleracion,
    MockStreamHandler.inline(
      onListen: (_, eventos) {
        if (hayError) eventos.error(code: 'NO_SENSOR');
      },
    ),
  );
}

void main() {
  testWidgets('borrar una nota y deshacer la recupera en su posición', (
    tester,
  ) async {
    simularSensor(tester);
    await tester.pumpWidget(const NotasGestosApp());
    await anadirNota(tester, 'Primera');
    await anadirNota(tester, 'Segunda');
    await anadirNota(tester, 'Tercera');

    // Las notas nuevas van arriba: Tercera, Segunda, Primera.
    await tester.tap(find.byTooltip('Borrar nota').at(1));
    await tester.pumpAndSettle(); // espera a que aparezca el SnackBar
    expect(find.text('Segunda'), findsNothing);
    expect(find.text('Nota borrada'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await tester.pump();
    final titulos = tester
        .widgetList<ListTile>(
          find.descendant(
            of: find.byType(ListView),
            matching: find.byType(ListTile),
          ),
        )
        .map((t) => (t.title as Text).data)
        .toList();
    expect(titulos, ['Tercera', 'Segunda', 'Primera']);
  });

  testWidgets('la nota borrada aparece en la papelera y se restaura', (
    tester,
  ) async {
    simularSensor(tester);
    await tester.pumpWidget(const NotasGestosApp());
    await anadirNota(tester, 'Comprar pan');

    await tester.drag(find.text('Comprar pan'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Comprar pan'), findsNothing);

    await tester.tap(find.text('Papelera').last);
    await tester.pumpAndSettle();
    expect(find.text('Comprar pan'), findsOneWidget);

    await tester.tap(find.byTooltip('Restaurar nota'));
    await tester.pumpAndSettle();
    expect(find.text('La papelera está vacía'), findsOneWidget);
  });

  testWidgets('sin acelerómetro se desactiva el interruptor', (tester) async {
    simularSensor(tester, hayError: true);
    await tester.pumpWidget(const NotasGestosApp());
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      if (find
          .text('Este dispositivo no tiene acelerómetro')
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }
    final interruptor = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Agitar para deshacer'),
    );
    expect(interruptor.value, isFalse);
    expect(find.text('Este dispositivo no tiene acelerómetro'), findsOneWidget);
  });
}
