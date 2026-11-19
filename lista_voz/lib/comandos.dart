/// Órdenes que entiende la lista controlada por voz.
enum Comando { anadir, borrar, leer, ayuda, desconocido }

/// Palabras clave (ya normalizadas) que activan cada orden.
const Map<Comando, List<String>> _sinonimos = {
  Comando.anadir: ['anadir', 'anade', 'nuevo', 'nueva', 'crear', 'crea'],
  Comando.borrar: ['borrar', 'borra', 'eliminar', 'elimina', 'quitar', 'quita'],
  Comando.leer: ['leer', 'lee', 'cuantos', 'cuantas', 'lista'],
  Comando.ayuda: ['ayuda', 'comandos'],
};

const Map<String, String> _tildes = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
};

/// Pasa el texto a minúsculas y quita tildes y eñes.
String normalizar(String texto) {
  final buffer = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    buffer.write(_tildes[letra] ?? letra);
  }
  return buffer.toString();
}

/// Convierte lo que ha reconocido el micrófono en una orden.
///
/// No distingue mayúsculas ni tildes, acepta sinónimos y busca la orden
/// dentro de la frase («por favor añade uno» es [Comando.anadir]).
/// Si no encuentra ninguna, devuelve [Comando.desconocido].
Comando interpretarComando(String texto) {
  final palabras = normalizar(texto)
      .split(RegExp(r'[^a-z0-9]+'))
      .where((p) => p.isNotEmpty);

  // Se devuelve la primera orden que aparece en la frase.
  for (final palabra in palabras) {
    for (final entrada in _sinonimos.entries) {
      if (entrada.value.contains(palabra)) return entrada.key;
    }
  }
  return Comando.desconocido;
}

/// Nombre de cada orden para mostrarlo en pantalla.
extension EtiquetaComando on Comando {
  String get etiqueta => switch (this) {
    Comando.anadir => 'añadir',
    Comando.borrar => 'borrar',
    Comando.leer => 'leer',
    Comando.ayuda => 'ayuda',
    Comando.desconocido => 'desconocida',
  };
}
