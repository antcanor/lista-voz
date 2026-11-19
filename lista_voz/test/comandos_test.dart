import 'package:flutter_test/flutter_test.dart';
import 'package:lista_voz/comandos.dart';

void main() {
  group('interpretarComando', () {
    test('no distingue mayúsculas ni tildes', () {
      expect(interpretarComando('Añade'), Comando.anadir);
      expect(interpretarComando('anade'), Comando.anadir);
      expect(interpretarComando('AÑADIR'), Comando.anadir);
    });

    test('acepta los sinónimos de añadir', () {
      for (final t in ['añadir', 'añade', 'nuevo', 'crear']) {
        expect(interpretarComando(t), Comando.anadir, reason: t);
      }
    });

    test('acepta los sinónimos de borrar', () {
      for (final t in ['borrar', 'borra', 'eliminar', 'quitar']) {
        expect(interpretarComando(t), Comando.borrar, reason: t);
      }
    });

    test('acepta los sinónimos de leer', () {
      for (final t in ['leer', 'lee', 'cuántos', 'lista']) {
        expect(interpretarComando(t), Comando.leer, reason: t);
      }
    });

    test('acepta los sinónimos de ayuda', () {
      expect(interpretarComando('ayuda'), Comando.ayuda);
      expect(interpretarComando('Comandos'), Comando.ayuda);
    });

    test('reconoce la orden dentro de una frase', () {
      expect(interpretarComando('por favor añade uno'), Comando.anadir);
      expect(
        interpretarComando('quiero que borres... no, quita el último'),
        Comando.borrar,
      );
      expect(interpretarComando('¿Cuántos elementos hay?'), Comando.leer);
    });

    test('el texto vacío es desconocido', () {
      expect(interpretarComando(''), Comando.desconocido);
      expect(interpretarComando('   '), Comando.desconocido);
    });

    test('cualquier otra cosa es desconocido', () {
      expect(interpretarComando('hola'), Comando.desconocido);
      expect(interpretarComando('añadidura'), Comando.desconocido);
    });
  });
}
