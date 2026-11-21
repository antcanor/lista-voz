# Actividad 2 · Agitar para deshacer

App Flutter (`notas_gestos/`) de notas en la que **agitar el móvil recupera la
última nota borrada**. El gesto es opcional y siempre tiene una alternativa
táctil (acción «Deshacer» del `SnackBar` y botón «Restaurar» en la papelera).

## Estructura

- `lib/detector_agitado.dart`: clase `DetectorAgitado` en Dart puro. Calcula
  el módulo √(x² + y² + z²), lo compara con el umbral (15 m/s² por defecto) e
  ignora las lecturas durante la pausa (1 s) tras cada sacudida. Recibe el
  instante como parámetro para poder probar la pausa sin esperar.
- `lib/detector_inclinacion.dart` (ampliación): `DetectorInclinacion`, que con
  el eje x de `accelerometerEventStream` detecta si el móvil se inclina a la
  izquierda o a la derecha.
- `test/`: pruebas unitarias de los dos detectores y pruebas de widget de la pantalla (deshacer, papelera y dispositivo sin acelerómetro).
- `lib/main.dart`: lista de notas, `Dismissible`, `SnackBar` con «Deshacer»,
  interruptores para activar los gestos, icono de estado en la `AppBar` y
  `NavigationBar` con las pestañas Notas y Papelera.

## Cómo ejecutarla

```
cd notas_gestos
flutter pub get
flutter test
flutter run
```

En el emulador: *Extended controls › Virtual sensors › Device pose* y mover el
móvil virtual con rapidez para simular la sacudida.

## Reflexión

### Umbral elegido

Probando con el móvil en la mano mientras se camina:

| Umbral | Resultado |
|--------|-----------|
| 10 m/s² | Demasiado sensible: al caminar rápido, al bajar escaleras o al dejar el móvil en la mesa con un golpe se recupera una nota sin querer. |
| **15 m/s²** | Caminando normal no se dispara; una sacudida intencionada de muñeca lo supera sin esfuerzo. |
| 25 m/s² | Ningún falso positivo, pero hay que agitar con mucha fuerza; varias sacudidas no se detectan y es incómodo (y poco accesible). |

Elijo **15 m/s²**: es el equilibrio entre no tener activaciones accidentales y
que el gesto sea fácil de hacer. Además, la pausa de 1 s evita que una sola
sacudida (que da varias lecturas seguidas por encima del umbral) recupere dos
notas.

### `userAccelerometerEventStream` frente a `accelerometerEventStream`

`accelerometerEventStream` mide la aceleración **incluida la gravedad**. Con el
móvil en reposo sobre la mesa da aproximadamente (0, 0, 9,8), es decir, un
módulo de ≈ 9,8 m/s² aunque no se mueva; en cualquier posición el módulo nunca
baja de ese valor. Con un umbral de 10 bastaría un pequeño movimiento para
superarlo, y habría que restar la gravedad a mano.

`userAccelerometerEventStream` da la aceleración **sin la gravedad** (la que
produce el usuario). En reposo marca ≈ (0, 0, 0), así que el módulo solo crece
cuando de verdad se mueve el móvil y el umbral mide directamente la fuerza de
la sacudida.

Para la ampliación sí se usa `accelerometerEventStream`, porque precisamente
interesa la gravedad: su reparto entre los ejes indica hacia dónde está
inclinado el móvil.

### WCAG 2.2 · 2.5.4 Activación mediante movimiento

El criterio pide que una función que se activa moviendo el dispositivo cumpla
dos condiciones, y la app cumple ambas:

1. **Alternativa con la interfaz**: lo mismo se puede hacer sin moverse. La
   nota se recupera con la acción «Deshacer» del `SnackBar` o con el botón
   «Restaurar» de la papelera; la pestaña se cambia tocando la
   `NavigationBar`.
2. **Se puede desactivar** para evitar activaciones accidentales: los
   interruptores «Agitar para deshacer» e «Inclinar para cambiar de pestaña»
   cancelan la suscripción al sensor. Un icono en la `AppBar` indica si el
   gesto está activo.

## Capturas

<!-- Añade aquí la captura del móvil o del emulador funcionando -->
