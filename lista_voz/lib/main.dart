import 'package:material_ui/material_ui.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'comandos.dart';

void main() => runApp(const ListaVozApp());

class ListaVozApp extends StatelessWidget {
  const ListaVozApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista por voz',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const PantallaLista(),
    );
  }
}

class PantallaLista extends StatefulWidget {
  const PantallaLista({super.key});

  @override
  State<PantallaLista> createState() => _PantallaListaState();
}

class _PantallaListaState extends State<PantallaLista> {
  final SpeechToText _voz = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  final List<String> _elementos = [];
  int _contador = 0;

  bool _disponible = false;
  bool _iniciando = true;
  bool _escuchando = false;
  String _motivoNoDisponible = '';
  String _transcripcion = '';
  String _ultimaOrden = '—';
  bool _ttsDisponible = false;
  String _ultimaRespuesta = '';

  // Ampliación: idiomas de reconocimiento.
  List<LocaleName> _idiomas = [];
  String _idioma = 'es_ES';

  @override
  void initState() {
    super.initState();
    _iniciarVoz();
  }

  Future<void> _iniciarVoz() async {
    bool disponible = false;
    try {
      // Pide el permiso de micrófono; devuelve false sin permiso o sin servicio.
      disponible = await _voz.initialize(
        onStatus: _alCambiarEstado,
        onError: _alFallar,
      );
    } catch (_) {
      disponible = false;
    }

    List<LocaleName> idiomas = [];
    if (disponible) {
      idiomas = await _voz.locales();
      final hayEspanol = idiomas.any((l) => l.localeId == 'es_ES');
      if (!hayEspanol && idiomas.isNotEmpty) {
        final sistema = await _voz.systemLocale();
        _idioma = sistema?.localeId ?? idiomas.first.localeId;
      }
    }
    _ttsDisponible = await _configurarTts();

    if (!mounted) return;
    setState(() {
      _disponible = disponible;
      _idiomas = idiomas;
      _iniciando = false;
      _motivoNoDisponible = disponible
          ? ''
          : 'Voz no disponible: falta el permiso de micrófono o el servicio '
                'de reconocimiento. Puedes usar los botones.';
    });
  }

  /// Configura la síntesis de voz. Devuelve false si no hay motor de voz.
  Future<bool> _configurarTts() async {
    try {
      // flutter_tts usa guion (es-ES); speech_to_text usa guion bajo (es_ES).
      await _tts.setLanguage(_idioma.replaceAll('_', '-'));
      await _tts.setSpeechRate(0.5);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _alCambiarEstado(String estado) {
    if (!mounted) return;
    setState(() => _escuchando = estado == SpeechToText.listeningStatus);
  }

  void _alFallar(SpeechRecognitionError error) {
    if (!mounted) return;
    setState(() => _escuchando = false);
    if (error.errorMsg == 'error_no_match' ||
        error.errorMsg == 'error_speech_timeout') {
      _mostrarAviso(
        'No he oído ninguna orden. Di «ayuda» para oír las órdenes.',
      );
    }
  }

  Future<void> _alternarEscucha() async {
    if (_escuchando) {
      await _voz.stop();
      return;
    }
    if (_ttsDisponible) await _tts.stop(); // que no se oiga a sí misma
    setState(() => _transcripcion = '');
    await _voz.listen(
      onResult: _alReconocer,
      listenOptions: SpeechListenOptions(
        localeId: _idioma,
        listenFor: const Duration(seconds: 5), // escucha como máximo 5 s
        partialResults: true, // transcripción mientras se habla
        cancelOnError: true,
      ),
    );
  }

  void _alReconocer(SpeechRecognitionResult resultado) {
    setState(() => _transcripcion = resultado.recognizedWords);
    // Solo se actúa con el resultado final; con los parciales se repetiría.
    if (resultado.finalResult) _ejecutarTexto(resultado.recognizedWords);
  }

  void _ejecutarTexto(String texto) {
    final comando = interpretarComando(texto);
    if (comando == Comando.desconocido) {
      setState(() => _ultimaOrden = 'desconocida');
      final oido = texto.trim().isEmpty ? '(nada)' : texto;
      final mensaje =
          'No he entendido «$oido». Di «ayuda» para oír las órdenes';
      _mostrarAviso(mensaje);
      _decir('No he entendido. Di ayuda para oír las órdenes');
      return;
    }
    _ejecutar(comando);
  }

  void _ejecutar(Comando comando) {
    String respuesta;
    switch (comando) {
      case Comando.anadir:
        _contador++;
        setState(() => _elementos.add('Elemento $_contador'));
        respuesta = 'Añadido el elemento $_contador';
      case Comando.borrar:
        if (_elementos.isEmpty) {
          respuesta = 'La lista está vacía';
        } else {
          final borrado = _elementos.last;
          setState(() => _elementos.removeLast());
          respuesta = 'Borrado el ${borrado.toLowerCase()}';
        }
      case Comando.leer:
        respuesta = switch (_elementos.length) {
          0 => 'La lista está vacía',
          1 => 'Hay 1 elemento',
          final n => 'Hay $n elementos',
        };
      case Comando.ayuda:
        respuesta = 'Puedes decir: añadir, borrar, leer o ayuda';
      case Comando.desconocido:
        return;
    }
    setState(() => _ultimaOrden = comando.etiqueta);
    _decir(respuesta);
  }

  /// Responde en voz alta y también en pantalla (por si no hay sonido).
  Future<void> _decir(String texto) async {
    setState(() => _ultimaRespuesta = texto);
    if (!_ttsDisponible) return;
    try {
      await _tts.stop(); // corta la frase anterior si aún se está leyendo
      await _tts.speak(texto);
    } catch (_) {
      _ttsDisponible = false;
    }
  }

  void _mostrarAviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _cambiarIdioma(String? idioma) async {
    if (idioma == null) return;
    setState(() => _idioma = idioma);
    _ttsDisponible = await _configurarTts();
  }

  @override
  void dispose() {
    // Libera el micrófono y el motor de voz.
    _voz.cancel();
    if (_ttsDisponible) _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista por voz'),
        actions: [
          IconButton(
            tooltip: 'Ayuda: órdenes disponibles',
            icon: const Icon(Icons.help_outline),
            onPressed: () => _ejecutar(Comando.ayuda),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_idiomas.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: DropdownMenu<String>(
                initialSelection: _idioma,
                label: const Text('Idioma'),
                leadingIcon: const Icon(Icons.language),
                expandedInsets: EdgeInsets.zero,
                onSelected: _cambiarIdioma,
                dropdownMenuEntries: [
                  for (final l in _idiomas)
                    DropdownMenuEntry(value: l.localeId, label: l.name),
                ],
              ),
            ),
          _PanelVoz(
            iniciando: _iniciando,
            disponible: _disponible,
            escuchando: _escuchando,
            motivo: _motivoNoDisponible,
            transcripcion: _transcripcion,
            ultimaOrden: _ultimaOrden,
            respuesta: _ultimaRespuesta,
          ),
          const Divider(height: 1),
          Expanded(
            child: _elementos.isEmpty
                ? const Center(child: Text('La lista está vacía'))
                : ListView.builder(
                    itemCount: _elementos.length,
                    itemBuilder: (context, i) => ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text(_elementos[i]),
                    ),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _ejecutar(Comando.anadir),
                      icon: const Icon(Icons.add),
                      label: const Text('Añadir'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _ejecutar(Comando.borrar),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Borrar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _ejecutar(Comando.leer),
                      icon: const Icon(Icons.volume_up_outlined),
                      label: const Text('Leer'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 64),
        child: FloatingActionButton.large(
          tooltip: !_disponible
              ? 'Micrófono no disponible'
              : _escuchando
              ? 'Dejar de escuchar'
              : 'Pulsa y di una orden',
          backgroundColor: !_disponible
              ? colores.surfaceContainerHighest
              : _escuchando
              ? colores.error
              : colores.primaryContainer,
          foregroundColor: !_disponible
              ? colores.outline
              : _escuchando
              ? colores.onError
              : colores.onPrimaryContainer,
          onPressed: _disponible ? _alternarEscucha : null,
          child: Icon(
            !_disponible
                ? Icons.mic_off
                : _escuchando
                ? Icons.graphic_eq
                : Icons.mic,
          ),
        ),
      ),
    );
  }
}

/// Muestra el estado del micrófono, la transcripción y la última orden.
class _PanelVoz extends StatelessWidget {
  const _PanelVoz({
    required this.iniciando,
    required this.disponible,
    required this.escuchando,
    required this.motivo,
    required this.transcripcion,
    required this.ultimaOrden,
    required this.respuesta,
  });

  final bool iniciando;
  final bool disponible;
  final bool escuchando;
  final String motivo;
  final String transcripcion;
  final String ultimaOrden;
  final String respuesta;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final estado = iniciando
        ? 'Preparando el reconocimiento de voz…'
        : !disponible
        ? motivo
        : escuchando
        ? 'Escuchando…'
        : 'Pulsa el micrófono y di una orden';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            estado,
            style: tema.textTheme.bodyMedium?.copyWith(
              color: disponible || iniciando
                  ? tema.colorScheme.onSurfaceVariant
                  : tema.colorScheme.error,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            transcripcion.isEmpty ? '…' : '«$transcripcion»',
            style: tema.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text('Última orden: $ultimaOrden', style: tema.textTheme.bodySmall),
          if (respuesta.isNotEmpty)
            Text(
              'Respuesta: $respuesta',
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.primary,
              ),
            ),
        ],
      ),
    );
  }
}
