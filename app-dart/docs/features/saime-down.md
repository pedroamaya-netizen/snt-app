# Feature: SAIME caído (foto de la cédula)

## Qué resuelve

Cuando el SAIME no responde, «Activa tu cuenta» se queda sin forma de
comprobar la identidad y la persona no puede entrar. El diseño del 14/12
(`diseños/SeniatApp-SAIME-caido-14-12`, pantallas `act-foto-cedula`,
`act-validar` y `act-validado`) propone dejarla seguir con una foto del frente
de su cédula y pedirle la validación del rostro más tarde, al iniciar sesión,
desde la campana o desde el carrusel del Inicio.

## Estado (2026-12-15)

| Parte | Estado |
|---|---|
| Pantalla «Sube una foto de tu cédula» (`CedulaPhotoScreen`) | Hecha, con tests. **Sin ruta** |
| Detectar que el SAIME está caído en «Activa tu cuenta» | Espera a backend |
| Enviar la foto | Espera a backend |
| Rostro pendiente al iniciar sesión, en la campana y en el carrusel | Espera a backend |

Lo pedido a backend está en Plane, **APLICACION-84** (tablero «Aplicacion
mobile»): un error propio para el SAIME caído (hoy llega como un 401 del
gateway), el endpoint de la foto, la marca de rostro pendiente en `signin` y
`me`, la validación del rostro con la sesión, el aviso del rostro pendiente y
el tono de los avisos.

## Endpoints que consume

Ninguno todavía. La pantalla recibe `onContinue(CedulaPhoto)` y devuelve el
mensaje de error o `null`; el envío se conecta cuando exista el endpoint de
APLICACION-84. Por la regla de [no simular](../../CLAUDE.md), no hay un
repositorio falso: sin backend, la pantalla no se ofrece.

## Modelo de datos

- **`CedulaPhoto`** (`features/recovery/domain/cedula_photo.dart`): los bytes
  sin recomprimir y su formato (`CedulaPhotoFormat.jpeg` o `.png`, con su
  `mimeType` para el envío).
- **`CedulaPhoto.check(bytes)`** decide si una foto sirve y devuelve
  `AcceptedCedulaPhoto` o `RejectedCedulaPhoto` con el problema: vacía,
  formato que no es JPG ni PNG, o más de 5 MB (`CedulaPhoto.maxBytes`, el
  límite del diseño).

## Estados de la pantalla

| Estado | UI | Transiciones |
|---|---|---|
| Buscando | Cámara trasera en la vista oscura, recuadro punteado, «Ubica tu cédula en el recuadro» | El OCR ve una cédula → viéndola |
| Viéndola | Recuadro continuo, «Quédate quieto, buscando la mejor toma…» | Tres lecturas iguales de la cédula escrita → foto tomada. Otra cédula → aviso y sigue buscando |
| Foto tomada | La foto con el sello, «Foto recibida», «Tomar otra foto»; «Continuar» se habilita | «Tomar otra foto» → buscando |
| Cámara apagada | Aviso (sin permiso, falla o 30 s sin foto) y «Intentar de nuevo» | «Intentar de nuevo» → buscando |
| Enviando | «Continuar» cargando | Error → aviso sobre la foto, que se conserva |

«Subir desde la galería» está siempre: apaga la cámara, abre el selector y
valida la foto. Si se cierra sin elegir, la cámara vuelve a buscar. Un error de
formato o tamaño se muestra con el texto del diseño y la cámara sigue.

## Rutas

Ninguna todavía. Va en «Activa tu cuenta», después de la cédula, cuando el
backend diga que el SAIME no responde.

## Decisiones de diseño

- **La foto se toma cuando el OCR lee la cédula que la persona escribió.** El
  diseño pide una captura automática con «la mejor toma»; el criterio es el de
  «Recuperar mis datos» (`StableCedulaReading`: tres cuadros seguidos con el
  mismo número), que ya probó funcionar con cédulas reales. Además evita subir,
  por descuido, la cédula de otra persona: si lee otro número, avisa y no la
  toma. El diseño no tiene ese aviso.
- **La foto de la galería no pasa por el OCR.** `TextRecognitionService` lee
  cuadros de la cámara, no archivos, y agregar otro lector no se justifica: el
  SENIAT revisa la foto de todos modos.
- **El formato se decide por el contenido, no por el nombre.** Se miran los
  primeros bytes (JPG `FF D8 FF`, PNG `89 50 4E 47 …`). Un HEIC del iPhone con
  nombre `.jpg` se rechaza. Si además la foto no se puede abrir (archivo
  dañado), la pantalla la descarta con «No pudimos abrir esa foto».
- **Nada se guarda en el teléfono.** `takePicture` borra el archivo temporal del
  plugin y la foto vive solo en memoria hasta enviarse.
- **30 s sin foto apagan la cámara**, para no gastar batería con la pantalla
  abierta; «Intentar de nuevo» la vuelve a encender.
- **Sin atajo de emulador.** El simulador no tiene cámara, pero la galería sí
  funciona ahí, así que no hace falta una foto de demostración.

## Fuera de alcance

- Las alertas y las notificaciones con el diseño del portal, que vienen del mismo
  diseño, están en [design-system.md](../design-system.md) (`InfoBanner`) y en
  [notifications.md](notifications.md).
- La validación del rostro pendiente (`act-validar` y `act-validado`) espera a
  backend: hoy no hay forma de saber que una cuenta la debe.

## Tests

- `test/features/recovery/domain/cedula_photo_test.dart`: formatos, contenido
  contra nombre, vacío y el límite exacto de 5 MB.
- `test/features/recovery/presentation/cedula_photo_screen_test.dart`: arranque
  solo de la cámara, captura con la cédula escrita, otra cédula, texto que no es
  cédula, «Tomar otra foto», galería (válida, dañada, otro formato, más de 5 MB,
  cancelada y reemplazando una foto), sin permiso, cámara que falla, tiempo
  vencido, error del envío y 320 px con letra al 160 %.
- No cubren la cámara ni el OCR reales: se prueban en un teléfono cuando la
  pantalla tenga ruta.
