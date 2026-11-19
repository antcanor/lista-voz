# Actividad 1 · Lista controlada por voz

App Flutter (`lista_voz/`) con una lista de elementos que se maneja con la voz:
se pulsa el micrófono, se dice una orden y la app la ejecuta y responde en voz
alta. Todo lo que se hace con la voz se puede hacer también con botones.

| Orden | Sinónimos | Respuesta |
|-------|-----------|-----------|
| Añadir | añadir, añade, nuevo, crear | «Añadido el elemento 3» |
| Borrar | borrar, borra, eliminar, quitar | «Borrado el elemento 3» / «La lista está vacía» |
| Leer | leer, lee, cuántos, lista | «Hay 3 elementos» |
| Ayuda | ayuda, comandos | Enumera las órdenes |

## Estructura

- `lib/comandos.dart`: enum `Comando` e `interpretarComando()` en Dart puro
  (sin mayúsculas ni tildes, sinónimos y orden dentro de una frase).
- `test/comandos_test.dart`: pruebas unitarias de la interpretación.
- `test/pantalla_lista_test.dart`: prueba de widget de los botones y del micrófono deshabilitado.
- `lib/main.dart`: pantalla con `SpeechToText` y `FlutterTts`, feedback
  visible, botones alternativos y selector de idioma (ampliación).
- `android/app/src/main/AndroidManifest.xml`: permiso `RECORD_AUDIO`,
  `INTERNET` y bloque `<queries>` para los servicios de voz.

## Cómo ejecutarla

```
cd lista_voz
flutter pub get
flutter test
flutter run
```

## Reflexión

### ¿El reconocimiento funciona en el dispositivo o en un servidor?

`speech_to_text` no trae un modelo propio: usa el reconocedor del sistema
(en Android, el servicio de Google). Al probarlo en **modo avión**:

- Si el móvil tiene descargado el paquete de idioma español sin conexión
  (Ajustes › Google › Voz › Reconocimiento de voz sin conexión), la app
  sigue reconociendo las órdenes: el modelo se ejecuta en el dispositivo.
- Si no lo tiene, `listen()` termina con el error `error_network` / sin
  resultados y la app muestra el aviso; en ese caso el audio se estaba
  enviando a los servidores de Google.

Comparado con los criterios de la UT:

| Criterio | En el dispositivo | En la nube |
|----------|-------------------|------------|
| Privacidad | El audio no sale del móvil | La voz (dato personal) viaja a un servidor de terceros |
| Coste | Gratis | Gratis para el usuario a través del sistema, pero gasta datos móviles |
| Latencia | Inmediata, no depende de la red | Depende de la cobertura; con mala red tarda o falla |
| Plataforma | Depende de que el fabricante tenga el modelo offline del idioma | Funciona en casi cualquier Android con servicios de Google |

Para unas órdenes cortas como las de esta app, el reconocimiento en el
dispositivo es suficiente y mejor en privacidad y latencia, por eso conviene
tener descargado el idioma.

### Situaciones en las que no se puede usar la voz

1. **Entorno ruidoso o en el que hay que estar en silencio** (una biblioteca,
   una clase, el metro). El reconocimiento falla o el usuario no quiere hablar.
   La app tiene los botones **Añadir**, **Borrar** y **Leer**, que hacen
   exactamente lo mismo que la voz, y las respuestas se ven en la lista.
2. **Sin permiso de micrófono o sin servicio de voz** (el usuario lo ha
   denegado, el dispositivo no tiene reconocedor, o una persona con
   dificultades del habla). `initialize()` devuelve `false`, el botón del
   micrófono aparece deshabilitado con el icono `mic_off` y un texto explica el
   motivo; la app sigue funcionando con los botones.

Además, si la orden no se entiende, un `SnackBar` muestra lo que se ha oído y
recuerda que se puede decir «ayuda».

## Capturas

<!-- Añade aquí la captura del móvil o del emulador funcionando -->
