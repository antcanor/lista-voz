import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'detector_agitado.dart';
import 'detector_inclinacion.dart';

void main() => runApp(const NotasGestosApp());

class NotasGestosApp extends StatelessWidget {
  const NotasGestosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notas con gestos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const PantallaNotas(),
    );
  }
}

class Nota {
  Nota(this.id, this.texto);
  final int id;
  final String texto;
}

/// Nota borrada junto con la posición que ocupaba.
class NotaBorrada {
  NotaBorrada(this.nota, this.posicion);
  final Nota nota;
  final int posicion;
}

class PantallaNotas extends StatefulWidget {
  const PantallaNotas({super.key});

  @override
  State<PantallaNotas> createState() => _PantallaNotasState();
}

class _PantallaNotasState extends State<PantallaNotas> {
  final _campo = TextEditingController();
  final List<Nota> _notas = [];

  /// Papelera: la última nota borrada está al final.
  final List<NotaBorrada> _papelera = [];
  int _siguienteId = 0;
  int _pestana = 0;

  final _detectorAgitado = DetectorAgitado();
  final _detectorInclinacion = DetectorInclinacion();
  StreamSubscription<UserAccelerometerEvent>? _subAgitado;
  StreamSubscription<AccelerometerEvent>? _subInclinacion;
  bool _agitarActivo = true;
  bool _inclinarActivo = false;

  @override
  void initState() {
    super.initState();
    _escucharAgitado();
  }

  // ---------- Sensores ----------

  void _escucharAgitado() {
    _detectorAgitado.reiniciar();
    _subAgitado =
        userAccelerometerEventStream(
          samplingPeriod: SensorInterval.gameInterval,
        ).listen(
          (e) {
            if (_detectorAgitado.procesar(e.x, e.y, e.z, DateTime.now())) {
              _alAgitar();
            }
          },
          onError: (_) => _sinSensor(),
          cancelOnError: true,
        );
  }

  void _escucharInclinacion() {
    _subInclinacion =
        accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
            .listen(
              (e) {
                switch (_detectorInclinacion.procesar(e.x, DateTime.now())) {
                  case Inclinacion.izquierda:
                    _irAPestana(0);
                  case Inclinacion.derecha:
                    _irAPestana(1);
                  case Inclinacion.ninguna:
                    break;
                }
              },
              onError: (_) => _sinSensor(),
              cancelOnError: true,
            );
  }

  void _detenerAgitado() {
    _subAgitado?.cancel();
    _subAgitado = null;
  }

  void _detenerInclinacion() {
    _subInclinacion?.cancel();
    _subInclinacion = null;
  }

  void _sinSensor() {
    _detenerAgitado();
    _detenerInclinacion();
    if (!mounted) return;
    setState(() {
      _agitarActivo = false;
      _inclinarActivo = false;
    });
    _mostrarAviso('Este dispositivo no tiene acelerómetro');
  }

  void _cambiarAgitar(bool activo) {
    setState(() => _agitarActivo = activo);
    activo ? _escucharAgitado() : _detenerAgitado();
  }

  void _cambiarInclinar(bool activo) {
    setState(() => _inclinarActivo = activo);
    activo ? _escucharInclinacion() : _detenerInclinacion();
  }

  void _alAgitar() {
    // Si no hay nada que deshacer, la sacudida no hace nada.
    if (_papelera.isEmpty) return;
    _deshacer(mensaje: 'Nota recuperada al agitar');
  }

  void _irAPestana(int pestana) {
    if (_pestana == pestana) return;
    setState(() => _pestana = pestana);
  }

  // ---------- Notas ----------

  void _anadir() {
    final texto = _campo.text.trim();
    if (texto.isEmpty) return;
    setState(() => _notas.insert(0, Nota(_siguienteId++, texto)));
    _campo.clear();
  }

  void _borrar(Nota nota) {
    final posicion = _notas.indexOf(nota);
    if (posicion < 0) return;
    setState(() {
      _notas.removeAt(posicion);
      _papelera.add(NotaBorrada(nota, posicion));
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Nota borrada'),
          action: SnackBarAction(label: 'Deshacer', onPressed: _deshacer),
        ),
      );
  }

  /// Recupera la última nota borrada en su posición original.
  void _deshacer({String? mensaje}) {
    if (_papelera.isEmpty) return;
    _restaurar(_papelera.last, mensaje: mensaje);
  }

  void _restaurar(NotaBorrada borrada, {String? mensaje}) {
    setState(() {
      _papelera.remove(borrada);
      final posicion = borrada.posicion.clamp(0, _notas.length);
      _notas.insert(posicion, borrada.nota);
    });
    if (mensaje != null) _mostrarAviso(mensaje);
  }

  void _vaciarPapelera() => setState(_papelera.clear);

  void _mostrarAviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  void dispose() {
    _detenerAgitado();
    _detenerInclinacion();
    _campo.dispose();
    super.dispose();
  }

  // ---------- Interfaz ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_pestana == 0 ? 'Notas' : 'Papelera'),
        actions: [
          Tooltip(
            message: _agitarActivo
                ? 'Agitar para deshacer está activo: agita el móvil para '
                      'recuperar la última nota borrada'
                : 'Agitar para deshacer está desactivado',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(
                _agitarActivo ? Icons.vibration : Icons.mobile_off,
                color: _agitarActivo
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Agitar para deshacer'),
            subtitle: const Text(
              'Agita el móvil para recuperar la última nota',
            ),
            secondary: const Icon(Icons.vibration),
            value: _agitarActivo,
            onChanged: _cambiarAgitar,
          ),
          SwitchListTile(
            title: const Text('Inclinar para cambiar de pestaña'),
            subtitle: const Text('Izquierda: Notas · Derecha: Papelera'),
            secondary: const Icon(Icons.screen_rotation_alt),
            value: _inclinarActivo,
            onChanged: _cambiarInclinar,
          ),
          const Divider(height: 1),
          Expanded(child: _pestana == 0 ? _vistaNotas() : _vistaPapelera()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _pestana,
        onDestinationSelected: _irAPestana,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.sticky_note_2_outlined),
            selectedIcon: Icon(Icons.sticky_note_2),
            label: 'Notas',
            tooltip: 'Ver las notas',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: _papelera.length,
              isLabelVisible: _papelera.isNotEmpty,
              child: const Icon(Icons.delete_outline),
            ),
            selectedIcon: const Icon(Icons.delete),
            label: 'Papelera',
            tooltip: 'Ver las notas borradas',
          ),
        ],
      ),
    );
  }

  Widget _vistaNotas() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _campo,
                  decoration: const InputDecoration(
                    labelText: 'Nueva nota',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _anadir(),
                ),
              ),
              IconButton.filled(
                tooltip: 'Añadir nota',
                icon: const Icon(Icons.add),
                onPressed: _anadir,
              ),
            ],
          ),
        ),
        Expanded(
          child: _notas.isEmpty
              ? const Center(child: Text('No hay notas'))
              : ListView.builder(
                  itemCount: _notas.length,
                  itemBuilder: (context, i) {
                    final nota = _notas[i];
                    return Dismissible(
                      key: ValueKey(nota.id),
                      background: Container(
                        color: Theme.of(context).colorScheme.errorContainer,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.delete),
                      ),
                      secondaryBackground: Container(
                        color: Theme.of(context).colorScheme.errorContainer,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.delete),
                      ),
                      onDismissed: (_) => _borrar(nota),
                      child: ListTile(
                        title: Text(nota.texto),
                        trailing: IconButton(
                          tooltip: 'Borrar nota',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _borrar(nota),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _vistaPapelera() {
    if (_papelera.isEmpty) {
      return const Center(child: Text('La papelera está vacía'));
    }
    // La más reciente arriba.
    final borradas = _papelera.reversed.toList();
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _vaciarPapelera,
            icon: const Icon(Icons.delete_forever),
            label: const Text('Vaciar papelera'),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: borradas.length,
            itemBuilder: (context, i) {
              final borrada = borradas[i];
              return ListTile(
                title: Text(borrada.nota.texto),
                subtitle: i == 0
                    ? const Text('Última borrada: se recupera al agitar')
                    : null,
                trailing: IconButton(
                  tooltip: 'Restaurar nota',
                  icon: const Icon(Icons.restore),
                  onPressed: () =>
                      _restaurar(borrada, mensaje: 'Nota restaurada'),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
