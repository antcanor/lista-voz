import 'package:flutter_test/flutter_test.dart';
import 'package:lista_voz/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // En las pruebas no hay micrófono ni motor de voz: la app debe seguir
  // funcionando con los botones.
  testWidgets('sin servicio de voz, el micrófono se deshabilita', (
    tester,
  ) async {
    await tester.pumpWidget(const ListaVozApp());
    // Deja terminar las llamadas a los plugins (fallan al no haber plataforma).
    final aviso = find.textContaining('Voz no disponible');
    for (var i = 0; i < 20 && aviso.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();
    }

    expect(find.byIcon(Icons.mic_off), findsOneWidget);
    expect(aviso, findsOneWidget);
  });

  testWidgets('los botones añaden, leen y borran elementos', (tester) async {
    await tester.pumpWidget(const ListaVozApp());
    await tester.pumpAndSettle();

    expect(find.text('La lista está vacía'), findsOneWidget);

    await tester.tap(find.text('Añadir'));
    await tester.tap(find.text('Añadir'));
    await tester.pump();
    expect(find.text('Elemento 1'), findsOneWidget);
    expect(find.text('Elemento 2'), findsOneWidget);
    expect(find.text('Respuesta: Añadido el elemento 2'), findsOneWidget);

    await tester.tap(find.text('Leer'));
    await tester.pump();
    expect(find.text('Respuesta: Hay 2 elementos'), findsOneWidget);

    await tester.tap(find.text('Borrar'));
    await tester.pump();
    expect(find.text('Elemento 2'), findsNothing);
    expect(find.text('Respuesta: Borrado el elemento 2'), findsOneWidget);
    expect(find.text('Última orden: borrar'), findsOneWidget);
  });
}
