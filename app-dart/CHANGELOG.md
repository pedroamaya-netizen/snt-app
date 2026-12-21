# Registro de versiones

Todas las entregas de SeniatApp a QA, de la más nueva a la más vieja. Cada sección corresponde a un
tag `vX.Y.Z+N` del repositorio y la escribe la skill `release` de Codex o Claude Code siguiendo
[docs/releases.md](docs/releases.md). El
formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/).

- **Número:** `X.Y.Z+N`. Mientras la app no esté en producción se queda en `0.x`: sube `Y` cuando la
  entrega trae algo nuevo y `Z` cuando solo trae correcciones. `N` es el número de build: sube en
  cada entrega y es el mismo en iOS y en Android.
- **Ambientes:** el mismo número vale para dev, staging y prod. El flavor decide a qué servidor
  apunta la app, no qué código tiene.

## [0.30.0+41] - 2026-12-14

Entregada a dev al cortarla; a staging, cuando se promueve (la rama `staging` apunta a la última promovida).
Android: `SeniatApp-<flavor>-v0.30.0+41.apk`. iOS: el mismo número, subido desde el Mac.
Cortada por: Ezequiel Frias.

### Novedades
- **Despachos**: nuevo acceso en el inicio de Facturación con las órdenes de entrega y las guías
  de despacho emitidas, con filtros por tipo y estado. _(solo dev)_
- **Guía de despacho**: para la mercancía que sale antes de facturar. Se cargan el destinatario,
  el motivo, el destino, el transporte y la mercancía, y se firma como las notas. _(solo dev)_
- **Orden de entrega**: desde el detalle de una factura emitida, la sección **Despacho de la
  mercancía** muestra cuánto falta por entregar de cada línea y permite **Crear orden de
  entrega** sin pasar de lo pendiente. Sin factura, la orden es un **Traslado interno**. _(solo dev)_
- En el detalle de una guía: **Registrar factura** (con una factura que la cite) y **Marcar
  entregada**. Cada despacho se descarga en PDF, sin precios ni IVA, y en XML. _(solo dev)_
- La **proforma** puede citar una guía pendiente de facturar; la factura la muestra en su detalle
  y en su PDF. _(solo dev)_
- **Despacho por QR desde la web**: al leer el código con «Escanear código» se revisa el despacho
  tal cual lo armó la web y se firma con la llave del teléfono. _(solo dev)_
- **Contribuyente formal**: los documentos de un emisor formal muestran destacada la leyenda
  «CONTRIBUYENTE FORMAL · SIN DERECHO A CRÉDITO FISCAL» en el documento y en el PDF, una sola vez.
  La proforma de un emisor formal también la muestra, y también la vista previa antes de firmar
  una factura, una proforma o una nota. _(solo dev)_
- **Revisión del entorno del teléfono**: antes de ingresar, activar la cuenta, recuperar la clave,
  hacer la prueba de vida, vincular la biometría, firmar o cambiar un contacto, la app revisa el
  entorno donde corre.
  - En un emulador con la build de producción: «SeniatApp no funciona en emuladores».
  - En un teléfono con root o jailbreak: un aviso que se muestra una vez por ejecución y que se
    puede aceptar para seguir.
  - Con Frida o una herramienta parecida conectada: «No podemos continuar en este teléfono».
  - En los emuladores de dev y staging no cambia nada.
- **Personalización de la factura**: la vista previa muestra el logo sobre blanco («Así sale en tu
  factura») y sobre fondo oscuro («Sobre fondo oscuro»). Si el logo es blanco o casi todo claro,
  avisa que casi no se verá en el papel blanco de la factura; se puede guardar igual. _(solo dev)_
- **Resumen para la Forma 30** en **Libros**, pestaña Ventas: las ventas del mes como las pide la
  declaración de IVA, por alícuota y tipo de documento, con el débito fiscal y el IVA que retuvieron
  tus compradores. Se puede ver el total, solo contribuyentes o solo no contribuyentes. _(solo dev)_
- **Lo que declaras en el mes**: la tarjeta con el saldo vuelve a verse y sale de tus dos libros
  (el IVA de tus ventas menos el de tus compras y las retenciones que te hicieron). **Ver el
  cálculo** muestra las líneas. _(solo dev)_
- **Personalización de la factura**: en Facturación, el acceso **Personalización** deja cargar el
  logo de la cuenta (PNG, JPG o WebP, hasta 2 MB y 4096 × 4096 píxeles), ver cómo queda,
  reemplazarlo y quitarlo. _(solo dev)_
- El PDF de las facturas, notas y proformas propias muestra el logo debajo del logo del SENIAT,
  también en los documentos ya emitidos. Los documentos recibidos salen como siempre. _(solo dev)_
- **Moneda de referencia** en la factura y la proforma: en el resumen, debajo del total (factura:
  en el paso de los productos, antes de **Cobrar**; proforma: en la revisión), se elige la moneda
  en que se muestra el equivalente del documento (dólar, euro, yuan, lira turca o rublo, según las
  tasas BCV del día). Encima se ven el equivalente y la tasa BCV con su fecha valor. El documento
  sigue en bolívares: solo cambia el equivalente. _(solo dev)_
- Con una moneda distinta del dólar, el resumen, el detalle del documento y el PDF muestran
  «Equivalente en EUR: € … (tasa BCV Bs. … · fecha valor …)». _(solo dev)_
- **Notas de crédito y de débito por cantidad**: en cada ítem de la factura que se ajusta ahora se
  elige **¿Cuántos?** y el **Precio de cada uno (sin IVA)**, y se ve el subtotal. Si se facturaron
  2 camisas, la nota de crédito arranca con las 2 a su precio, como en la factura. _(solo dev)_
- La nota de crédito no deja devolver más unidades de las facturadas: avisa «No puede pasar de 2,
  la cantidad facturada.». _(solo dev)_
- **Nota de crédito con tipo de ajuste y motivo libre**: ahora se elige el **Tipo de ajuste**
  («Error en el precio (facturé de más)», «Devolución de bienes o servicios» o «Anulación de la
  operación») y se escribe el **Motivo** con tus palabras, hasta 250 caracteres, con contador.
  Los dos son obligatorios. _(solo dev)_
- El PDF de la nota de crédito muestra el **Tipo de ajuste** antes del **Motivo**. _(solo dev)_
- **Nota de crédito por QR desde la web con tipo y motivo libre**: al leer el código, la pantalla de
  revisión muestra el **Tipo de ajuste** y el **Motivo** que se escribió en la web, y la nota se firma
  con ellos. _(solo dev)_
- **Promociones y regalos en la factura y la proforma**: en el paso de los ítems, **Agregar una
  promoción o regalo** permite elegir el producto, el monto que se rebaja (hasta el monto del
  producto; un regalo es el monto completo) y el texto con que sale en la factura. Es un descuento:
  rebaja la base imponible y el IVA se calcula sobre el monto rebajado. _(solo dev)_
- El **Resumen** muestra la promoción debajo de su producto, la fila **Descuento** y la base y el IVA
  ya rebajados. _(solo dev)_
- El PDF de la factura muestra el **% Desc.** de cada línea, el texto de la promoción y el
  **Descuento** en los totales. _(solo dev)_
- La factura a crédito muestra **Vence el** en su detalle y en el PDF. _(solo dev)_
- El botón **Abrir la app SENIAT** de la web (y su código QR) abre la pantalla del certificado, con
  **Revocar certificado**. Si hay que iniciar sesión primero, la pantalla se abre al entrar. _(solo dev)_
- **Emitidas** muestra **Total facturado (neto) sin IGTF** (facturas menos notas de crédito más
  notas de débito, sin las anuladas) y **Documentos** (facturas, proformas y notas), como la web.
  Los dos siguen a la búsqueda. _(solo dev)_
- **Aviso al receptor** en el resultado de la emisión de una factura o una nota: dice si se envió al
  correo del receptor (con el correo enmascarado), si se está enviando, si el receptor no tiene correo
  registrado (verá el documento en sus recibidas) o si no se pudo avisar por correo. «Enviando aviso
  al receptor…» se actualiza solo. _(solo dev)_
- **Seguimiento** del detalle de facturas y notas con los datos del SENIAT: emisión, aviso por correo
  al receptor y retención de IVA. Con la retención hecha, «Ver el comprobante de retención» abre el
  comprobante. _(solo dev)_

### Cambios
- La clave nueva acepta los mismos caracteres especiales que el portal fiscal: **_ * - +**. La lista
  de requisitos dice **Al menos un carácter especial (_ * - +)** y suma **Solo letras sin acento,
  números y _ * - +**, que se desmarca si la clave lleva otro símbolo (como **@** o **.**), una
  letra con acento o una **ñ**. Sale al crear la cuenta en **Soy nuevo**, en **Olvidé mi
  contraseña** y en **Cambiar clave** del perfil. Una clave que ya existe con otro símbolo sigue
  sirviendo para entrar.
- **Comprobante de retención**: la pantalla del comprobante (al emitirlo, al revisarlo y la del
  proveedor) ahora muestra el PDF en pantalla, igual que facturas y notas. Lo que se ve es
  exactamente lo que se descarga con **PDF**; tocar el documento lo amplía. _(solo dev)_
- **PDF del comprobante rediseñado** con el formato oficial de tributos y el estilo de la factura:
  título «Comprobante de retención del impuesto al valor agregado», Nº de control y Nº de
  comprobante, fechas, QR, período fiscal, datos del agente y del beneficiario, tabla por alícuota
  con totales, firma electrónica y el pie legal. La hoja va apaisada. _(solo dev)_
- El aviso del pago en **Divisas** dice que todo pago en divisas, total o parcial, lleva el IGTF del
  3 %, sea cual sea el tipo de contribuyente. _(solo dev)_
- **Solicitar certificado**: la casilla de custodia dice que la llave queda guardada en el
  «módulo interno del SENIAT», sin nombrar la infraestructura. _(solo dev)_
- **Moneda de referencia**: el selector pasó al **Resumen**, debajo del total y del equivalente. En
  la factura, el resumen se ve en el paso de los productos, sin abrir **Cobrar**; al cambiar la
  moneda, el equivalente y la tasa cambian al momento. La tasa BCV se muestra una sola vez. Con
  solo la tasa del dólar, el selector aparece deshabilitado. _(solo dev)_
- La alícuota adicional se muestra como «16 % + 15 % adic.»: la base una vez y el IVA en dos partes
  (16 % y 15 %), en cada asiento, en los totales y en el Excel. _(solo dev)_
- Cada asiento con retención muestra el número y la fecha del comprobante; el Excel también los
  lleva. _(solo dev)_
- **PDF** descarga el libro que arma el SENIAT, en vez del que armaba la app. _(solo dev)_
- La nota de crédito ya no ofrece «Descuento posterior»: el descuento se aplica en la factura. _(solo dev)_
- La nota de débito no cambia: sigue con su lista de motivos. _(solo dev)_
- La alícuota adicional se muestra como **16 % + 15 %** (antes «31 %»), y su IVA sale en dos filas:
  **IVA 16 % (base adicional)** e **IVA 15 % adicional**, en el resumen, el detalle y el PDF. _(solo dev)_
- La nota de crédito de una factura con promociones propone el valor de cada línea ya rebajado, y
  la anulación por QR acredita ese mismo valor. _(solo dev)_
- La lista de requisitos de la clave nueva dice **Al menos un número** y **Al menos un carácter
  especial (_ * - +)**, porque se admite más de uno de cada uno. Sale al crear la cuenta en
  **Soy nuevo**, en **Olvidé mi contraseña** y en **Cambiar clave** del perfil.
- La lista de la clave de firma del **Certificado de facturación** también dice «Al menos»: **Al
  menos una letra mayúscula**, **Al menos una letra minúscula**, **Al menos un número** y **Al
  menos un símbolo (por ejemplo . @ # * -)**. Solo en dev, donde Facturación está encendida.
- En iPhone, desinstalar y volver a instalar la app ya no conserva la cuenta anterior: la primera
  vez que se abre después de instalarla borra la sesión, el usuario recordado y el ingreso con
  Face ID o huella que hubiera guardados. Android ya funcionaba así.
- Actualizar la app (instalarla encima de la anterior) no cierra la sesión.
- La pantalla del certificado y la solicitud ya no dicen que la clave se escribe en cada firma: con
  el certificado del teléfono, cada firma se confirma en el teléfono. _(solo dev)_
- El resultado de **Nueva factura** ya no dice que la factura le llega por correo: el estado real
  del correo aparece debajo. _(solo dev)_
- Si el contribuyente está en una situación que no le permite entrar (por ejemplo **restricción de
  portal**), la app cierra la sesión al abrirla, o al volver a la app si el cambio se hizo con la
  sesión abierta. Sobre el inicio de sesión aparece **No puedes usar la app con esta cuenta** y
  **Para más información, comunícate con el SENIAT.**, sin decir cuál es la situación.
- Con la sesión cambiada a una empresa no se revisa: el servidor tampoco lo hace.

### Correcciones
- **Bloqueo por clave equivocada** en **Autenticación biométrica**, **Vincular teléfono** y
  **Cambiar clave**: tras 3 claves erradas la espera ya no es siempre de una hora. La primera vez es
  de 10 minutos y cada bloqueo siguiente dura más (20, 40 y hasta 60 minutos). El aviso «Espera para
  volver a intentarlo» cuenta el tiempo que indica el servidor.
- El mensaje de clave incorrecta ahora dice «Clave incorrecta. Si te equivocas 3 veces, tendrás que
  esperar al menos 10 minutos para intentarlo de nuevo.».
- Al actualizar la app se olvida un bloqueo de una hora que haya quedado de la versión anterior.
- **Solicitar certificado**: la clave de firma acepta cualquier símbolo (por ejemplo `.`, `@`, `-`),
  no solo `# $ * !`. Siguen sin valer la ñ, los acentos, los espacios y símbolos como €. _(solo dev)_
- **Vence el** de una factura a crédito muestra la fecha de vencimiento del pago que guarda el
  documento, y ya no la fecha de validez de la proforma de la que salió. _(solo dev)_
- Tocar dos veces seguidas **Cobrar** (o **Firmar** en la factura rápida, la proforma, las notas y
  el comprobante de retención) abría dos hojas de firma y pedía la huella dos veces. Ahora se abre
  una sola. _(solo dev)_

### Qué probar
1. Perfil › Seguridad › Autenticación biométrica › Activar: escribe una clave equivocada 3 veces.
   Cada vez sale «Clave incorrecta…» con el aviso de los 10 minutos.
2. Intenta una cuarta vez, con cualquier clave: aparece «Espera para volver a intentarlo» con una
   cuenta regresiva de unos 10 minutos y el botón queda deshabilitado.
3. Cierra y abre la app: la cuenta regresiva sigue donde iba.
4. Al llegar a cero, el botón vuelve solo. Repite los pasos 1 y 2: la espera ahora es de unos
   20 minutos.
5. Al terminar esa espera, activa la biometría con la clave correcta. Si vuelves a equivocarte
   3 veces después, la espera vuelve a ser de 10 minutos.
6. El bloqueo es el mismo en Cambiar clave: si estás bloqueado en uno, el otro muestra la misma
   cuenta regresiva.
7. En **Olvidé mi contraseña**, llegar a **Crea tu nueva clave** y escribir `Abcdef1_`: todos los
   requisitos se marcan y **Aceptar** se habilita.
8. Agregar `@` al final (`Abcdef1_@`): se desmarca solo **Solo letras sin acento, números y
   _ * - +** y **Aceptar** se apaga.
9. Probar `Abcdef1.`: no se marcan ni el especial ni la fila de caracteres permitidos.
10. Revisar la misma lista en **Cambiar clave** del perfil y al crear la cuenta en **Soy nuevo**.
11. Como agente de retención, emite un comprobante desde **Ver retenciones pendientes**: al terminar
   debe verse el PDF del comprobante en pantalla, con los botones **PDF** y **XML** debajo. _(solo dev)_
12. Toca **PDF** y compara el archivo compartido con lo que se ve en pantalla: deben ser iguales. _(solo dev)_
13. Revisa en el PDF el Nº de control del comprobante, el QR y el pie con la Providencia
   SNAT/2026/00093. _(solo dev)_
14. Abre un comprobante emitido antes de esta versión: el Nº de control debe salir «—», sin QR, y el
   pie solo con la Providencia. _(solo dev)_
15. En Facturación, tocar **Despachos** y luego **Nueva guía de despacho**. Tocar **Continuar** sin datos:
   debe pedir el RIF del destinatario y el motivo. Completar, agregar dos líneas (una con
   decimales, por ejemplo 2,5) y firmar. Debe mostrar «Guía de despacho emitida». _(solo dev)_
16. Abrir la guía: estado **Pendiente de facturar**. Descargar el PDF: no debe tener precios ni
   IVA y debe llevar el logo del emisor si está configurado. _(solo dev)_
17. Crear una proforma eligiendo esa guía en **Guía de despacho**, convertirla en factura y
   comprobar que el detalle y el PDF de la factura muestran la guía. _(solo dev)_
18. Volver a la guía, **Registrar factura** y elegir esa factura: pasa a **Facturada**. Luego
   **Marcar entregada**: pasa a **Entregada**. _(solo dev)_
19. Desde una factura emitida con varias unidades, **Crear orden de entrega**: escribir una
   cantidad mayor a la pendiente debe avisar «Quedan X por entregar.». Entregar una parte y ver
   en la factura **Entrega parcial** y lo que falta; entregar el resto y ver **Entrega completa**
   (ya no ofrece crear otra orden). _(solo dev)_
20. En **Despachos**, **Traslado interno (orden sin factura)**: se emite sin factura. _(solo dev)_
21. Desde la web, crear un despacho con QR y leerlo con la app: la revisión debe coincidir con la
   web; al firmar, la web lo detecta. Leer el mismo QR otra vez no debe duplicarlo. _(solo dev)_
22. Con un emisor formal, abrir una factura o una proforma: la leyenda formal aparece destacada una
   sola vez en el documento y en el PDF descargado. Con un emisor ordinario no aparece. _(solo dev)_
23. Con un emisor formal, llegar a **Revisa y firma** de una factura nueva, una proforma o una nota:
   la vista previa muestra la leyenda formal antes de firmar. Con un emisor ordinario no aparece. _(solo dev)_
24. En **Nueva factura**, elegir **Divisas** al cobrar: el aviso dice «Todo pago en divisas, total o
   parcial, lleva el IGTF del 3 %.». _(solo dev)_
25. Instalar la build de staging en un emulador y en un teléfono normal: ingresar, vincular la
   biometría y cambiar un contacto. No debe aparecer ningún aviso.
26. En la build de dev, firmar una factura de prueba: no debe aparecer ningún aviso.
27. Instalar la build de producción en un emulador e intentar ingresar, **Activa tu cuenta** y
   **Recuperar mi clave**: cada uno muestra «SeniatApp no funciona en emuladores».
28. En un teléfono con root, abrir la app e intentar ingresar: aparece el aviso de root. Aceptarlo
   permite seguir, y no vuelve a salir hasta cerrar y abrir la app.
29. En un teléfono con Frida activo, tocar **Iniciar sesión**: aparece «No podemos continuar en este
   teléfono» y no se puede seguir. Apagar Frida no lo quita: hay que cerrar y abrir la app.
30. **Facturación → Solicitar certificado**, paso de la clave: la casilla dice «…quede guardada en
   el módulo interno del SENIAT…» y en ninguna parte aparece «HSM». _(solo dev)_
31. **Facturación → Personalización**: elegir un logo oscuro: se ve en los dos fondos y no hay
   aviso. _(solo dev)_
32. Elegir un logo blanco con fondo transparente: aparece «Tu logo es muy claro: sobre el papel
   blanco de la factura casi no se verá. Usa una versión oscura o con fondo de color.» y el logo se
   guarda igual. Salir y volver a entrar: el aviso sigue. _(solo dev)_
33. Reemplazarlo por uno oscuro: el aviso desaparece. _(solo dev)_
34. **Nueva factura** con un producto: en el paso de los productos, el **Resumen** muestra
   «Equivalente en USD: US$ …» y «Tasa BCV USD: Bs. … · fecha valor …»; elegir «EUR · Euro» en
   **Moneda de referencia**: cambia a «Equivalente en EUR: € …» y «Tasa BCV EUR: …» sin tocar
   **Cobrar**, y la tasa no aparece repetida en otra parte. _(solo dev)_
35. **Nueva proforma**, revisión: el selector está en el resumen y la tasa del dólar ya no sale
   aparte bajo el total. _(solo dev)_
36. **Solicitar certificado**, paso de la clave: «Clave.2026x», «Fact@2026x» y «Fact-2026x» cumplen
   todas las reglas; «Fact€2026x» y «Fact 2026x» no («Solo letras sin acentos, números y símbolos,
   sin espacios»). _(solo dev)_
37. Entrar a **Facturación** > **Libros** con un mes que tenga una factura con alícuota adicional:
   el asiento dice «16 % + 15 % adic.: base …, IVA 16 % … + 15 % …» y los totales traen las dos
   partes del IVA. _(solo dev)_
38. En la pestaña **Ventas**, bajar hasta **Resumen para la Forma 30** y cambiar entre **Total**,
   **Contribuyentes** y **No contribuyentes**: el débito fiscal cambia y las alícuotas sin
   movimiento no aparecen. _(solo dev)_
39. Con compras en el mismo mes, revisar **Lo que declaras**: el saldo es el IVA de las ventas menos
   el de las compras y las retenciones; si las compras superan a las ventas, dice «Nada que pagar»
   y el crédito pasa al mes siguiente. _(solo dev)_
40. Tocar **PDF** en Ventas y en Compras: se abre la hoja de compartir con el PDF del libro. _(solo dev)_
41. Un asiento retenido muestra «Retención: comprobante Nº … del dd/mm/aaaa». _(solo dev)_
42. **Facturación → Personalización** sin logo: dice «Aún no tienes logo». Tocar **Elegir imagen** y
   elegir un PNG o JPG: aparece la vista previa y el aviso «Logo guardado». _(solo dev)_
43. Abrir cualquier factura propia y ver el PDF: el logo sale debajo del logo del SENIAT, sin
   deformarse. Descargarlo: el archivo trae el mismo logo. _(solo dev)_
44. Abrir una factura recibida: sale sin el logo. _(solo dev)_
45. Elegir una imagen de más de 2 MB o de más de 4096 píxeles: dice por qué no sirve y no la sube. _(solo dev)_
46. **Reemplazar el logo** con otra imagen: los PDF muestran la nueva. _(solo dev)_
47. **Quitar el logo** → **Cancelar** no cambia nada; **Quitar el logo** en la hoja lo quita y los
   PDF vuelven a salir solo con el logo del SENIAT. _(solo dev)_
48. **Nueva factura** con un producto: el **Resumen** sobre **Cobrar** dice «Equivalente en USD:
   US$ …», «Tasa BCV USD: Bs. … · fecha valor …» y, debajo, **Moneda de referencia** en
   «USD · Dólar estadounidense». Elegir «EUR · Euro»: el equivalente pasa a «Equivalente en EUR:
   € …» y la tasa a la del euro, al momento. _(solo dev)_
49. Tocar **Cobrar**: el resumen de la hoja dice «Equivalente en EUR: € …» con la tasa. Firmar y
   abrir el documento: el detalle y el PDF muestran la misma línea. _(solo dev)_
50. Con «USD», el detalle y el PDF del documento quedan como antes (sin línea nueva). _(solo dev)_
51. **Nueva proforma**: la moneda se elige en la revisión, antes del resumen. _(solo dev)_
52. Una factura a crédito convertida de una proforma: **Vence el** del detalle y del PDF es la
   fecha de emisión más los días de crédito, no la validez de la proforma. _(solo dev)_
53. Emitir una factura con un ítem de cantidad 2. Desde esa factura, **Nota de crédito**: marcar el
   ítem; debe arrancar en 2 con el precio de cada uno de la factura. Subir a 3 y tocar
   **Continuar**: debe avisar que no puede pasar de 2. Volver a 2 y firmar: la nota muestra
   cantidad 2. _(solo dev)_
54. **Nota de débito** sobre la misma factura: el ítem arranca en 1 y sin precio; poner 2 a un
   precio cualquiera y firmar. _(solo dev)_
55. En **Facturar**, con los ítems listos, tocar **Cobrar** dos veces rápido: debe abrirse una sola
   hoja y pedir la huella una sola vez. _(solo dev)_
56. Desde la web, crear una nota con cantidad 2 y leer su QR con la app: debe mostrar la cantidad
   2 y firmar sin errores. _(solo dev)_
57. Desde una factura propia, **Nota de crédito**: marcar un ítem y tocar **Continuar** sin elegir
   tipo ni escribir motivo. Debe avisar «Selecciona una opción.» y «Escribe el motivo.». _(solo dev)_
58. Elegir **Error en el precio (facturé de más)**, escribir un motivo y ver que el contador sube.
   Intentar pasar de 250 caracteres: el campo no deja escribir más. _(solo dev)_
59. Continuar, revisar la vista previa (debe mostrar el tipo y el motivo), firmar y abrir la nota:
   el PDF muestra **Tipo de ajuste** y **Motivo**. _(solo dev)_
60. Repetir con **Devolución de bienes o servicios** y con **Anulación de la operación**. _(solo dev)_
61. **Nota de débito** sobre la misma factura: sigue con la lista de motivos, sin tipo de ajuste,
   y se firma como antes. _(solo dev)_
62. Desde la web, crear una nota de crédito con QR (por ejemplo, **Devolución de bienes o servicios** con
   un motivo propio) y leerlo con la app: la revisión debe mostrar el tipo y el motivo tal cual, y
   al firmar, la nota emitida debe mostrarlos en su PDF. _(solo dev)_
63. Desde la web, una nota de débito con QR: se lee y se firma como antes. _(solo dev)_
64. Un código de nota de una versión anterior de la web sigue leyéndose y firmándose. _(solo dev)_
65. **QR grande**: desde la web, una nota de crédito con un motivo largo (cerca de 250 caracteres, con
   tildes) y varios ítems (unos 10). El QR sale más denso que antes. Leerlo con la cámara de la app
   apuntando a la pantalla: debe leerse y mostrar el motivo completo. Probar también uno al límite que
   la web todavía acepte. _(solo dev)_
66. **Nueva factura**: un producto «Silla», cantidad 2, precio 100,00 y otro «Mesa», cantidad 1,
   precio 300,00, los dos al 16 %. Tocar **Agregar una promoción o regalo**, elegir «1. Silla»,
   monto 50,00 y texto «Promoción 2x1». El botón debe decir **Cobrar Bs. 522,00**. _(solo dev)_
67. Tocar **Cobrar**: el resumen muestra «Promoción 2x1» con -50,00 bajo la silla, **Descuento**
   Bs. -50,00, base Bs. 450,00 e IVA Bs. 72,00. Firmar y abrir el PDF: la silla con **% Desc.**
   25,00 % y total 150,00, y **Descuento** 50,00 en los totales. _(solo dev)_
68. Escribir un monto mayor que el del producto: debe decir «No puede pasar del monto del
   producto.» y no deja cobrar. Sin producto o sin texto tampoco deja seguir. _(solo dev)_
69. **Regalo completo**: monto igual al del producto; esa línea queda en 0 en el total. _(solo dev)_
70. **Nueva proforma** con una promoción: la revisión y la vista previa muestran el descuento;
   guardarla y verla. _(solo dev)_
71. Un producto con alícuota **16 % + 15 %**: el resumen y el PDF muestran «Base imponible 16 % +
   15 %», «IVA 16 % (base adicional)» e «IVA 15 % adicional». _(solo dev)_
72. Factura **a crédito** a 30 días: su detalle y su PDF muestran **Vence el** con la fecha. _(solo dev)_
73. **Nota de crédito** sobre la factura del punto 1: la silla propone 2 × 75,00. **Anulación** de
   esa factura por QR desde la web: se lee, se firma y acredita 522,00. _(solo dev)_
74. En **Olvidé mi contraseña**, llegar a **Crea tu nueva clave**: la lista dice **Al menos una
   letra mayúscula y una minúscula**, **Al menos un número** y **Al menos un carácter especial
   (_ * - +)**. Escribir una clave con dos números y dos caracteres especiales: todos los
   requisitos se marcan y **Aceptar** se habilita.
75. Revisar la misma lista en **Cambiar clave** del perfil y al crear la cuenta en **Soy nuevo**.
76. En un iPhone, iniciar sesión y activar el ingreso con biometría.
77. Desinstalar la app y volver a instalarla desde TestFlight. Al abrirla, sale la bienvenida y
   después el inicio de sesión sin el usuario precargado ni el acceso con biometría.
78. Con la sesión iniciada, actualizar la app a una versión nueva desde TestFlight sin
   desinstalar: abre directo en la sesión.
79. En el teléfono de prueba (build dev de depuración), con sesión: abrir el enlace
   `seniat://app/facturas/certificado` (por ejemplo, escaneando el QR de la web con la cámara). Se
   abre **Certificado de facturación** con **Revocar certificado**. **Volver** lleva al Inicio. _(solo dev)_
80. Cerrar sesión y abrir el mismo enlace: pide iniciar sesión y, al entrar, abre la pantalla del
   certificado. _(solo dev)_
81. **Facturación → Emitidas**: comparar **Total facturado (neto) sin IGTF** y **Documentos** con los
   de la web para la misma cuenta. Escribir un cliente en el buscador: los dos cambian. _(solo dev)_
82. Con el certificado del teléfono activo, la pantalla del certificado dice «Cada firma la confirmas
   en este teléfono…» y no menciona la clave. _(solo dev)_
83. Emitir una factura a un cliente con correo registrado: el resultado muestra «Enviando aviso al
   receptor…» y, en menos de dos minutos, «Enviada al correo del receptor …». Tocar **Ver la
   factura**: abre esa factura y en **Seguimiento** se ve «Aviso enviado al receptor». _(solo dev)_
84. Emitir una factura a un cliente sin correo: el resultado dice «El receptor no tiene correo
   registrado: verá la factura en sus recibidas». _(solo dev)_
85. Emitir una nota de crédito: el resultado nombra «la nota de crédito» y **Ver la nota** la abre. _(solo dev)_
86. Una factura cuyo cliente, agente de retención, ya emitió el comprobante: en **Seguimiento** del
   emisor aparece «Comprobante de retención emitido» y el enlace abre el comprobante. _(solo dev)_
87. Iniciar sesión con un contribuyente activo y dejar la app abierta.
88. En el portal, cambiarle la situación a **restricción de portal**.
89. Mandar la app a segundo plano, esperar al menos 5 minutos y volver: se cierra la sesión y sale
   el aviso.
90. Con la situación todavía restringida, intentar entrar otra vez: el servidor rechaza el ingreso
   (hoy dice «Clave incorrecta»; se pidió a backend un mensaje propio) o, si llega a abrirse, la
   app cierra la sesión con el mismo aviso.
91. Devolver la situación a activo: se puede entrar normalmente.

### Problemas conocidos
- Después del tercer error el botón sigue activo; el bloqueo aparece al intentar por cuarta vez.
- Si el sistema anterior del SENIAT tiene la cuenta bloqueada, el servidor no dice cuánto falta y
  la app espera una hora.
- El Nº de control propio, el QR y el pie completo dependen de que el servidor ya los envíe; mientras
  no lo haga, todos los comprobantes se ven como uno viejo (punto 4). _(solo dev)_
- Un despacho emitido no se puede anular. _(solo dev)_
- Una build iOS Release o Profile abierta desde Xcode muestra el bloqueo del depurador: es lo
  esperado. Para probar, abrir la app desde el icono.
- En un emulador de Android con root (imagen de Google APIs) no aparece el aviso de root: Android
  no le deja ver a la app las señales de root de ese emulador. Para ver el aviso hace falta un
  teléfono con root real, o pedir a desarrollo que lo prepare en el emulador.
- El saldo aún no incluye lo que te quedó a favor de meses anteriores, y no se puede cerrar el
  mes: el sistema todavía no lo guarda. _(solo dev)_
- Si el servidor de pruebas no tiene publicado el PDF de los libros, **PDF** muestra un error. _(solo dev)_
- Mientras el gateway no publique la ruta del logo en dev, la pantalla dice «Aún no tienes logo» y
  guardarlo da error. _(solo dev)_
- El cobro rápido no tiene selector: usa el dólar. _(solo dev)_
- Si solo hay tasa del dólar, el selector aparece deshabilitado. Sin ninguna tasa no aparece. _(solo dev)_
- Las notas de crédito emitidas antes de este cambio muestran solo el **Motivo**, sin tipo. _(solo dev)_
- Si la nota no cabe en el QR (muchísimos ítems), la web avisa que es muy larga para el QR. _(solo dev)_
- El **Cobro rápido** todavía no ofrece promociones. _(solo dev)_
- Un producto admite una sola promoción. _(solo dev)_
- El enlace solo abre la app en la build dev de depuración de Android; en iOS todavía no. _(solo dev)_
- Si el seguimiento no responde, el resultado no muestra el aviso y el detalle muestra el
  seguimiento de antes. _(solo dev)_

## [0.29.0+40] - 2026-12-08

Ambiente: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.29.0 (40) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.29.0+40.apk` y `SeniatApp-staging-v0.29.0+40.apk`.

La facturación electrónica sigue encendida solo en dev: todo lo de **Facturar** de esta versión se
prueba en dev. Staging recibe el freno de la clave actual y la medición de uso.

### Novedades
- **Comprobantes de retención de IVA** (dev): el agente de retención ve en Facturación los documentos
  recibidos que esperan comprobante (**Ver retenciones pendientes**), emite y firma el comprobante de
  cada factura o nota, puede **Retener el 100 % aunque corresponda el 75 %** y descarga el
  comprobante en PDF y XML. El proveedor ve en el detalle de su factura «Retención: comprobante Nº …».
- **Libro de compras** (dev) con la retención de cada asiento, y en la pestaña Compras el agente
  descarga el TXT de la forma 35 por mes o por quincena.
- **Factura general** (dev): el primer paso permite elegir **General** o **Personalizada**. La
  general sale a nombre de «Cliente», sin pedir cédula ni RIF.
- **Cobrar** (dev): la factura se arma en dos pasos (cliente e ítems) y **Cobrar Bs. …** abre una
  hoja con forma de pago, condición, resumen y firma.
- **Pago mixto** (dev): parte en divisas y parte en bolívares; el IGTF se calcula solo sobre lo
  pagado en divisas.
- La app registra qué pantallas se visitan (Google Analytics) en staging. No envía datos personales
  ni lo que se escribe; dev no envía nada.

### Cambios
- Facturar (dev): del cliente persona natural se piden solo nombre y RIF. A una empresa (RIF J, G o
  C) se le pide el **Domicilio fiscal**, precargado y editable; sin él no se puede continuar.
- Facturar (dev): la cantidad lleva − y + dentro de la caja, en la misma fila que **Precio de cada
  uno**.
- Detalle de una factura emitida (dev): las notas se emiten desde **¿Hay que corregir esta
  factura?** con **Cobré de más** (nota de crédito) y **Cobré de menos** (nota de débito). Reenviar
  y las demás acciones pasaron al botón **Más acciones**.
- Inicio de Facturación (dev): la tarjeta grande es **Facturar**; el acceso que decía «Factura» ahora
  dice **Con QR**.

### Correcciones
- Perfil › Biometría, **Vincular teléfono** y **Cambiar clave**: tras 3 claves actuales erradas en
  una hora, el botón se desactiva y un aviso muestra cuánto falta («Espera para volver a
  intentarlo»), en vez de seguir activo con un error genérico. Cada clave errada avisa del límite.

### Qué probar
1. Perfil › Seguridad → activar la biometría con una clave actual errada: avisa que a las 3 hay que
   esperar una hora. A la tercera, el botón queda desactivado con la cuenta regresiva, también en
   **Cambiar clave** y **Vincular teléfono**.
2. (Dev) Facturación → **Facturar** → **General**: sin cliente; agregar ítems con − y +, **Cobrar**,
   elegir forma de pago y firmar.
3. (Dev) **Personalizada** con un RIF J: aparece **Domicilio fiscal** precargado; vaciarlo impide
   seguir. Con una cédula no aparece.
4. (Dev) Pago **Mixto**: escribir un monto en divisas menor al total; el IGTF cambia según ese monto.
   Un monto que cubre todo pide elegir Divisas.
5. (Dev) Una factura emitida → **¿Hay que corregir esta factura?** → **Cobré de más** y **Cobré de
   menos**; **Más acciones** abre Reenviar.
6. (Dev) Con un agente de retención: **Ver retenciones pendientes** → un documento → firmar el
   comprobante; descargar PDF y XML. Con el proveedor, abrir esa factura: muestra el comprobante.
7. (Dev) Libros → Compras: asientos con su retención y descarga del TXT de la forma 35.

### Problemas conocidos
- Las retenciones y el libro de compras dependen de rutas nuevas del servidor; si dan error en dev,
  reportarlo con la pantalla y la hora.
- «Reenviar al cliente» solo muestra el aviso: todavía no reenvía la factura.
- Escanear el QR del comprobante de RIF puede mostrar «Certificado no disponible»: esa página es la
  de verificación del SENIAT, no de la app.
- Agregar o modificar otra dirección puede seguir fallando en staging; eliminar funciona.

## [0.28.0+39] - 2026-12-07

Ambiente: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.28.0 (39) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.28.0+39.apk` y `SeniatApp-staging-v0.28.0+39.apk`.

Staging no recibía una versión desde 0.26.0 (37): sus notas de QA suman también lo de 0.27.0. En dev
sigue encendida la facturación electrónica con la verificación de identidad de Apacuana; staging no
la lleva.

### Novedades
- **Pagar por internet**: el detalle de un compromiso del estado de cuenta ofrece **Pagar por
  internet** a quien puede pagar (la persona, o en una empresa quien tenga ese permiso). Muestra la
  planilla, permite copiar su número y abre la página del banco.
- Los pagos no conciliados del estado de cuenta muestran el banco y la referencia.
- **Salir de esta empresa**: desde la cuenta personal, en **Mis empresas**, la ficha de una empresa
  permite desvincularse. Si es el único representante legal, la app explica que no puede salir.
- **Accionistas** de una empresa se leen del SAREN, con su participación cuando llega. Si la empresa
  no está en el SAREN, la pestaña lo dice.
- La actividad de la empresa nombra el módulo de cada acción e indica su resultado; también registra
  invitaciones, cambios de cargo y salidas.

### Cambios
- Los accesos rápidos del Inicio de empresa dependen de los permisos reales: quien puede aprobar o
  invitar ve **Personas y accesos**; el resto, **Cartelera fiscal**.
- Rechazar una solicitud de acceso pide un **Motivo (opcional)**. Revocar un acceso o rechazar una
  invitación solo piden confirmación.
- Quien todavía no está invitado a usar la app ve al iniciar sesión «Tu cuenta todavía no tiene
  acceso a SeniatApp. Podrás entrar cuando recibas la invitación.».
- Los campos de dirección solo aceptan letras, números, espacios y `. , - / #`: los emojis y otros
  símbolos llegaban al registro como «?» y se veían así en el comprobante de RIF.

### Correcciones
- El aviso de RIF inactivo del Inicio ya no muestra la situación interna del contribuyente.
- **Calendario** se actualiza al tirar hacia abajo, al volver a la pestaña y al volver a la app: una
  declaración con monto a pagar ya no queda fuera hasta cerrar la app.
- Perfil › Seguridad: tras varios intentos fallidos con la huella o el rostro, **Desactivar** explica
  que la biometría está bloqueada en vez de no hacer nada. Lo mismo al ver el RIF desde el login y al
  firmar.

### Qué probar
1. Estado de cuenta → un compromiso pendiente → **Pagar por internet**: carga la planilla, copia su
   número y abre la página del banco. En una empresa, solo con el permiso de pago.
2. Estado de cuenta → pagos no conciliados: cada uno muestra banco y referencia.
3. Cuenta personal → Perfil → **Mis empresas** → una empresa → **Salir de esta empresa** → confirmar:
   la empresa desaparece de la lista y de **Cambiar de perfil**.
4. En una empresa → **Accionistas**: la lista coincide con el SAREN.
5. Inicio de empresa con un usuario que puede aprobar o invitar (ve **Personas y accesos**) y con
   otro que no (ve **Cartelera fiscal**).
6. Rechazar una solicitud con y sin motivo; revocar un acceso; rechazar una invitación.
7. Escribir un emoji en una dirección: no se acepta.
8. **Calendario**: hacer una declaración con monto, volver a la pestaña o tirar hacia abajo: aparece
   sin cerrar la app.
9. Perfil › Seguridad → **Desactivar** la biometría fallando la huella hasta que el sistema la
   bloquee: aparece el aviso; tras esperar, desactivar funciona.

### Problemas conocidos
- Escanear el QR del comprobante de RIF puede mostrar «Certificado no disponible»: esa página es la
  de verificación del SENIAT, no de la app. Se está revisando.
- Agregar o modificar otra dirección puede fallar en staging; eliminar funciona. Se está revisando
  con el texto del error que reporte QA.

## [0.27.0+38] - 2026-12-07

Ambiente: dev (servidor de desarrollo, datos de prueba).
iOS: TestFlight, build 0.27.0 (38) en SeniatApp.
Android: `SeniatApp-dev-v0.27.0+38.apk`.

Solo dev: staging sigue en 0.26.0 (37). En dev sigue encendida la facturación electrónica con la
verificación de identidad de Apacuana.

### Novedades
- Aviso antes de que la sesión venza: 2 minutos antes de cerrarse por inactividad aparece «¿Sigues
  ahí?» con cuenta regresiva, **Seguir conectado** y **Cerrar sesión**. Diez minutos antes del límite
  de 8 horas sale «Tu sesión se cerrará pronto».
- Al vencer, la sesión se cierra sola en el momento, aunque la app no esté pidiendo nada, y el login
  explica por qué: «Tu sesión se cerró por inactividad», «Tu sesión llegó a su límite de 8 horas» o
  «Tu sesión terminó».
- **Actualiza la app**: si el SENIAT marca como mínima una versión más nueva que la instalada, la app
  muestra «Hay una versión nueva de SeniatApp» con **Actualizar** y no deja seguir.

### Cambios
- Icono nuevo: el isotipo del SENIAT sobre fondo blanco. Las notificaciones también lo llevan.
- **Olvidé mi contraseña** ya no dice si un usuario existe: con cualquier usuario sigue al paso del
  código y ya no muestra el nombre ni el RIF del titular. En ese paso, **¿No te llegó el código?**
  ofrece recuperar los datos o ir al canal asistido.
- Los cargos se llaman igual en la empresa y en la persona: «Accionista» (antes «Socio» en la
  empresa) y «Autorizado» (antes «Autorizado uso internet»).
- El requisito de la clave dice «Al menos una letra mayúscula y una minúscula».
- **Facturación (solo dev):** el PDF de una nota de crédito o débito nombra la factura que ajusta con
  «Nº de Factura Afectada», «Fecha de Factura Afectada» y, si llega, «Monto de Factura Afectada».

### Correcciones
- **Datos personales y RIF** y **Datos de la empresa y RIF** muestran el domicilio fiscal completo,
  con parroquia y municipio, igual que el PDF del comprobante.
- Cambiar a una empresa, o volver al perfil personal, ya no puede cerrar la sesión de golpe.

### Qué probar
1. Iniciar sesión y dejar la app quieta 28 minutos: aparece «¿Sigues ahí?». **Seguir conectado** la
   cierra y la sesión sigue. Repetir y esperar a que termine la cuenta: vuelve al login con «Tu sesión
   se cerró por inactividad».
2. Con la app en segundo plano más de 30 minutos, al volver se cierra la sesión con el mismo aviso.
3. Perfil → **Datos personales y RIF**: el domicilio fiscal trae parroquia y municipio y coincide con
   el del PDF de **Descargar**. Lo mismo con una empresa.
4. En una empresa: **Usuarios autorizados**, sus solicitudes e **Invitar usuario** dicen
   «Accionista» y «Autorizado», igual que **Cambiar de perfil**.
5. **Olvidé mi contraseña** con un usuario que no existe: llega al paso del código sin decir que no
   existe. **¿No te llegó el código?** muestra las dos salidas.
6. Cambiar a una empresa y volver varias veces seguidas, entrando a pantallas que cargan datos: la
   sesión no se cierra.
7. Icono nuevo en la pantalla de inicio y en las notificaciones.
8. **Actualiza la app** solo se ve si se sube el mínimo en Firebase: coordinarlo con desarrollo antes
   de probarlo.

### Problemas conocidos
- Escanear el QR del comprobante de RIF puede mostrar «Certificado no disponible»: esa página es la
  de verificación del SENIAT, no de la app. Se está revisando.
- Aprobar o rechazar solicitudes con los cargos 02 (Accionista) y 05 (Administrador) sigue en revisión.

## [0.26.0+37] - 2026-12-03

Ambiente: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.26.0 (37) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.26.0+37.apk` y `SeniatApp-staging-v0.26.0+37.apk`.

Staging no recibía una versión desde 0.22.0 (33): sus notas de QA suman también lo de 0.23.0 a 0.25.0.
En dev sigue encendida la facturación electrónica con la verificación de identidad de Apacuana; staging
no la lleva.

### Novedades
- Perfil → **Domicilios** tiene **Otras direcciones**: lista las direcciones que no son el domicilio
  fiscal, con **Agregar dirección**, editar y eliminar (pide confirmar). Con la sesión de una empresa,
  solo quien puede administrar los datos de la empresa ve los botones.
- Si el RIF no está activo, el carrusel del Inicio abre con «Tu RIF no está activo», la situación en el
  SENIAT y «Acude a tu oficina del SENIAT para regularizarlo». No tiene botón.
- En el selector de apps del teléfono, la vista previa de SeniatApp muestra el fondo de la app en vez de
  su contenido.
- Android: una copia de SeniatApp que no firmó el SENIAT muestra «Esta copia de SeniatApp no es oficial»
  y no deja iniciar sesión, activar la cuenta ni recuperar los datos. Las instaladas desde Firebase App
  Distribution son oficiales.
- **Facturación (solo dev):**
  - El **Lector QR** funciona en iPhone; antes decía «Lector no disponible».
  - El QR de una proforma hecha en la web abre la proforma lista para firmar con la huella o el rostro.
    Una proforma vencida o ya recibida no se ofrece para firmar, y una ya convertida abre su factura.
  - El QR de una nota de crédito o débito hecha en la web muestra la nota, sin editarla, y la firma.
  - Las notas de crédito y débito se emiten desde la sección **Emitir nota** de una factura emitida.
  - El documento en pantalla es el mismo PDF que se descarga. Tocar una página la abre a pantalla
    completa, con zoom. Un borrador dice «se asigna al firmar» en el número y el número de control, y
    no lleva QR.

### Cambios
- Perfil → **Cambiar clave** abre directo el formulario de la clave. Ya no pasa por «Seguridad y
  privacidad», que repetía **Dispositivos y sesiones** y **Autenticación biométrica**.
- Las iniciales de una persona son su primer nombre y su primer apellido en el Inicio, en Perfil y en
  **Cambiar de perfil**; antes cada pantalla las sacaba a su manera.
- Android staging no deja tomar capturas ni grabar la pantalla, como en producción. Dev sí.
- iPhone: la sesión y la vinculación del teléfono ya no viajan en la copia de seguridad a otro iPhone.
  Al actualizar, la sesión se conserva.
- La app queda lista para el nuevo token de sesión del servidor: renovarlo ya no cierra la sesión ni
  hace fallar las pantallas que estaban cargando.

### Qué probar
1. iPhone con sesión abierta y teléfono vinculado: actualizar desde TestFlight. Sigue la sesión;
   al cerrarla, **Ingresar** con la huella o el rostro y **Mi RIF** sin conexión funcionan.
2. Perfil → **Domicilios** → **Otras direcciones**: agregar una dirección, editarla y eliminarla.
   Repetir en una empresa con un cargo que no administra sus datos: no aparecen los botones.
3. Con un RIF que no está activo: el Inicio abre con «Tu RIF no está activo».
4. Abrir el selector de apps con SeniatApp abierta: la vista previa no muestra datos. En Android
   staging, una captura de pantalla sale en negro o el sistema la impide.
5. Perfil → **Cambiar clave** abre el formulario de una vez.
6. Las iniciales del avatar coinciden en el Inicio, en Perfil y en **Cambiar de perfil**.
7. Android: la app instalada desde Firebase no muestra «Esta copia de SeniatApp no es oficial».
8. Solo dev: en iPhone, Inicio → **Lector QR** lee un código. Leer el QR de una proforma de la web y
   firmarla; leer el de una nota de crédito y firmarla. Abrir una factura emitida → **Emitir nota**.
   Al revisar una factura antes de emitirla se ve el PDF; tocar la página lo abre con zoom.

### Problemas conocidos
- **Otras direcciones** y el aviso del RIF dependen del servidor: si no envía la situación del RIF, el
  aviso no aparece.
- En Android staging, para reportar hace falta fotografiar o grabar la pantalla con otro teléfono.
- Siguen los problemas conocidos de 0.25.0 (36).

## [0.25.0+36] - 2026-11-30

Ambiente: dev (servidor de desarrollo, datos de prueba).
iOS: TestFlight, build 0.25.0 (36) en SeniatApp.
Android: `SeniatApp-dev-v0.25.0+36.apk`.

En dev sigue encendida la facturación electrónica con la verificación de identidad de Apacuana.

### Novedades
- **La biometría ya no es obligatoria.** En **Vincula este teléfono**, **Ahora no, entro con mi clave**
  deja el teléfono vinculado sin huella ni rostro. En el ingreso con el teléfono vinculado, **Ingresar**,
  **Mi RIF** y **Facturar** piden la clave; sin conexión quedan apagados. Desde Perfil → Seguridad →
  **Autenticación biométrica** se activa o se desactiva; para desactivarla se confirma con la huella o
  el rostro.
- Mientras la biometría no esté activa en el teléfono, el carrusel del Inicio muestra primero una
  invitación **Recomendado** para activarla.
- **Olvidé mi contraseña:** **Reenviar código**, y pedir el código por el otro medio después de un envío,
  piden antes el código de verificación de la imagen, en una hoja que sube desde abajo. El primer envío
  no lo pide.
- Cuando el servidor ya no manda más códigos para un correo o un teléfono (en la activación, en
  «Recuperar mis datos» y al cambiar un contacto), el botón queda apagado con **Sin más reenvíos**.
- **Facturación (solo dev):** la factura nueva y el cobro con QR ya no tienen el paso de pago. Debajo de
  los ítems van **Forma de pago** (Bolívares | Divisas) y **Condición de pago** (Contado | Crédito), con
  el plazo del crédito y, en una proforma, su vigencia. El IVA de cada ítem se elige entre 31 %, 16 %,
  8 % y Exento. El asistente pasa de 4 a 3 pasos.

### Cambios
- **Configurar después** de **Vincula este teléfono** se reemplazó por **Ahora no, entro con mi clave**.
- Las tarjetas del carrusel del Inicio son todas azules; el tipo de aviso lo dice una etiqueta de
  color. Con la facturación encendida, **Facturación electrónica** va en la grilla de accesos del Inicio.
- Si no se puede enviar un código porque el servicio no responde, el aviso dice que no se envió,
  en vez de pedir reintentar con el mismo código.
- En «Recuperar mis datos», una verificación de identidad ya usada en otra recuperación lleva a
  empezar de nuevo desde la cédula. En **Activa tu cuenta**, si el servidor no puede leer los datos de
  la verificación de identidad, la app vuelve al inicio con un aviso en vez de quedarse en el domicilio.
  En dev el servidor todavía no rechaza esos casos.

### Qué probar
1. Olvidé mi contraseña: escribir el usuario, elegir el correo y, pasado el minuto, tocar **Reenviar
   código**. Sube la hoja con la imagen: escribir el código y tocar **Enviar código**; llega uno nuevo.
2. En esa hoja, un código de imagen mal escrito muestra el error sin cerrarla. Cerrar la hoja no manda
   nada y deja la pantalla como estaba.
3. Después de un envío, tocar **Cambiar método** y elegir el teléfono: también pide la imagen.
4. Reenviar hasta agotar los códigos: el último toque avisa «Ya pediste todos los códigos…» sin pedir
   la imagen, y el último código sirve.
5. En la activación o en «Recuperar mis datos», reenviar el código del mismo correo hasta que el
   servidor diga que llegó al máximo: el botón queda en **Sin más reenvíos** y no se vuelve a habilitar.
6. Entrar con usuario y clave en un teléfono con huella o rostro y tocar **Ahora no, entro con mi
   clave**. Cerrar sesión: **Ingresar**, **Mi RIF** y **Facturar** piden la clave.
7. Perfil → Seguridad → **Autenticación biométrica**: activarla y desactivarla (pide la huella o el
   rostro para desactivar). Con la biometría apagada, el Inicio muestra primero **Recomendado**.
8. Solo dev: Inicio → Facturación → factura nueva: 3 pasos, forma y condición de pago debajo de los
   ítems, e IVA de 31 %, 16 %, 8 % o Exento en cada ítem. Lo mismo en el cobro con QR.

### Problemas conocidos
- Si el servidor de dev todavía no exige la imagen en el reenvío de **Olvidé mi contraseña**, la app la
  pide igual y el código llega igual.
- Siguen los problemas conocidos de 0.24.0 (35).

## [0.24.0+35] - 2026-11-30

Ambiente: dev (servidor de desarrollo, datos de prueba).
iOS: TestFlight, build 0.24.0 (35) en SeniatApp.
Android: `SeniatApp-dev-v0.24.0+35.apk`.

En dev sigue encendida la facturación electrónica con la verificación de identidad de Apacuana.

### Novedades
- **Vincula este teléfono** tiene **Configurar después**: entra al Inicio sin vincular. La vinculación
  se vuelve a ofrecer en el próximo ingreso con usuario y clave, y se puede activar en Perfil →
  Seguridad → **Autenticación biométrica**.
- El inicio del ingreso con el teléfono vinculado muestra el logo vertical del SENIAT.
- **Facturación (solo dev):** **Libros** se habilita y muestra el libro de ventas del mes con los datos
  del servidor, con base e IVA en las columnas de 16, 8 y 31 %. El mes se elige entre los últimos doce.

### Correcciones
- Android: si la vinculación del teléfono fallaba con «No pudimos usar la biometría de este teléfono»,
  la persona quedaba atrapada en esa pantalla. Ahora puede seguir con **Configurar después**.

### Qué probar
1. Entrar con usuario y clave en un teléfono con huella o rostro: en **Vincula este teléfono**, tocar
   **Configurar después**. Entra al Inicio sin vincular.
2. Cerrar sesión y entrar otra vez con usuario y clave: vuelve a ofrecer la vinculación.
3. En Android, si **Activar mi huella** muestra «No pudimos usar la biometría…», **Configurar después**
   deja seguir. Reportar marca, modelo y versión de Android del teléfono.
4. Perfil → Seguridad → **Autenticación biométrica**: activa la vinculación desde ahí.
5. Con el teléfono vinculado, el inicio del ingreso muestra el logo vertical.
6. Solo dev: Inicio → Facturación → **Libros**: aparece el libro de ventas del mes;
   cambiar de mes.

### Problemas conocidos
- En algunos Android la vinculación con la huella sigue fallando: se está buscando la causa. Mientras
  tanto, **Configurar después** permite entrar con usuario y clave.
- **Libros (solo dev):** el libro de compras y el resumen del período todavía no los da el servidor;
  compras muestra un aviso y no se puede exportar.
- Siguen los problemas conocidos de 0.23.0 (34).

## [0.23.0+34] - 2026-11-30

Ambiente: dev (servidor de desarrollo, datos de prueba).
iOS: TestFlight, build 0.23.0 (34) en SeniatApp.
Android: `SeniatApp-dev-v0.23.0+34.apk`.

En dev sigue encendida la facturación electrónica con la verificación de identidad de Apacuana.

### Novedades
- **Activa tu cuenta** reemplaza a «¿Cómo has usado el SENIAT hasta hoy?»: en el login, la tarjeta
  «Activa tu cuenta · Con tu cédula, en pocos minutos» pide solo la cédula y el SENIAT decide el camino.
  Quien tenía usuario del portal reactiva su cuenta; quien es nuevo la crea; quien ya la activó ve
  «Tu cuenta ya está activa».
- Los dos caminos siguen el mismo orden de 5 pasos: rostro, **Tu cuenta**, correo, teléfono, domicilio
  fiscal y «Crea tu usuario y tu clave». El domicilio se guarda antes de la clave y viene precargado
  («Buscando tu domicilio»). Un error de la cédula sale debajo de ella y el del captcha, debajo del
  captcha.
- **Tu cuenta** y la pantalla final muestran las empresas de la persona en el SAREN, cada una como
  «Vinculada» o «Sin activar». Si alguna está sin activar, el aviso dice cómo activarla desde
  **Mis empresas**.
- «Tus datos personales» solo aparece si el SAIME no trae alguno de esos datos.
- **Teléfono vinculado:** al entrar con usuario y clave en un teléfono con huella o rostro, la app pide
  vincular el teléfono. Después, el login muestra **Ingresar** con la huella o el rostro y los
  **Accesos rápidos** sin iniciar sesión: **Mi RIF** (pide la huella o el rostro y funciona sin conexión)
  y **Facturar**.
- Si se cancela la huella o el rostro, aparece «Ingresar como ms*****5» con **Ingresa con tu contraseña**
  (el campo aparece en la misma tarjeta) y **Desvincular este teléfono**. Tras 3 intentos fallidos con la
  biometría, pide la contraseña.
- Si cambian las huellas o rostros del teléfono, los accesos rápidos se desactivan con el aviso
  «Accesos rápidos desactivados» y vuelven al entrar con la contraseña.
- El login y el ingreso con el teléfono vinculado muestran la versión de la app al pie
  («Versión 0.23.0»).
- **Facturación (solo dev):** el cliente se busca por RIF o por cédula (V o E). El paso 1 abre en la
  búsqueda por RIF y **Prefiero escanear su código** abre el lector de una vez. Si el certificado de
  facturación está activo pero este teléfono no tiene su llave, **Nueva factura** se detiene en el
  paso 1 y lleva al certificado (las proformas no se bloquean). **Facturar** desde el login abre una
  factura nueva; «Atrás» lleva al Inicio.

### Cambios
- Desde el login ya no se entra a los caminos de empresa: se activan desde la sesión, en
  **Mis empresas**.
- «Reactivar mi cuenta» abre **Activa tu cuenta**.
- La bienvenida, la ayuda y los pasos comunes usan los textos de «Activa tu cuenta».
- **Facturación (solo dev):** el resumen del mes ya no muestra «IVA cobrado».

### Qué probar
1. Login → **Activa tu cuenta** con la cédula de una cuenta del portal sin activar: rostro, **Tu cuenta**
   con sus empresas, correo, teléfono, domicilio precargado y clave nueva; al final vuelve al login con
   el usuario escrito.
2. Lo mismo con una cédula sin cuenta: crea la cuenta y termina en «Tu cuenta está activa».
3. Con una cédula que ya activó su cuenta: aparece «Tu cuenta ya está activa».
4. Escribir una cédula mal formada: el error sale bajo la cédula.
5. Onboarding pendiente: completar el domicilio y cerrar. Si falta confirmar el correo o el
   teléfono, la app lo pide y cierra sin volver a pedir el domicilio.
6. Entrar con usuario y clave en un teléfono con huella o rostro: pide vincular el teléfono. Cerrar
   sesión: el login muestra **Ingresar**, los accesos rápidos y «Versión 0.23.0» al pie.
7. **Mi RIF** desde el login pide la huella o el rostro y abre el RIF, también en modo avión.
8. Cancelar la huella o el rostro → **Ingresa con tu contraseña**: la clave se escribe en la misma
   tarjeta. **Desvincular este teléfono** vuelve al login de siempre.
9. Solo dev: **Facturar** desde el login entra directo a una factura nueva. Buscar el cliente con
   V-12345678 (cédula) y con un RIF.

### Problemas conocidos
- «Tu cédula ya está en el SENIAT» (cédula en el registro sin RIF) solo informa: su camino todavía no
  existe en el servidor.
- El ingreso con el teléfono vinculado necesita un teléfono físico: en el simulador no hay huella ni
  rostro.
- Siguen los problemas conocidos de 0.22.0 (33).

## [0.22.0+33] - 2026-11-27

Ambiente: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.22.0 (33) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.22.0+33.apk` y `SeniatApp-staging-v0.22.0+33.apk`.

Staging no recibía una versión desde 0.17.0 (27): sus notas de QA suman también lo de 0.18.0 a 0.21.0.
En dev sigue encendida la facturación electrónica con la verificación de identidad de Apacuana; staging
no la lleva.

### Novedades
- **Dispositivos y sesiones**, en Perfil y en Seguridad: muestra dónde está abierta la cuenta, con
  «Actual» en este teléfono y **Cerrar** en las demás. Los avisos de un ingreso desde otro dispositivo
  preguntan «¿Fuiste tú?» con **Sí, soy yo** y **No soy yo**. **No soy yo** lleva a cambiar la clave. Si el
  aviso es de este mismo teléfono, pide confirmar y cierra la sesión.
- Al iniciar sesión, la app envía el modelo del teléfono, la versión del sistema y la de la app.
  Eso es lo que aparece en **Dispositivos y sesiones**.
- **Cambiar clave**, en Perfil, muestra «Última vez: hace …» si la clave se cambió alguna vez.
- **Calendario** marca en rojo como «Vencido» las obligaciones pasadas sin cumplir y deja retroceder hasta
  doce meses.
- Los avisos de **De interés** en el Inicio muestran en el botón el texto que envía el servidor, como
  «Conocer más».
- **Recuperar mis datos** ya no pide el captcha de entrada: aparece solo cuando el servidor lo solicita,
  como en el login.
- Los avisos nuevos de la bandeja (invitaciones, solicitudes de acceso aprobadas o rechazadas y cambio del
  domicilio fiscal) abren su pantalla: **Solicitudes** de Empresas, **Personas y accesos** o el domicilio
  fiscal.
- **Facturación (solo dev):** con la sesión de una empresa, **Certificado** ofrece **Activar certificado de
  facturación electrónica**. La firma usa la llave del teléfono de la persona que entró a la empresa.

### Cambios
- «Recuperando tu cuenta SENIAT…» muestra el nombre y el usuario SENIAT en vez del RIF. Al cambiar a una
  empresa sin nombre conocido dice «Cambiando a la empresa» en vez de su RIF.
- Inicio: ya no aparece la tarjeta «Sin informaciones». Si no hay avisos, no se muestra **De interés**.

### Correcciones
- Android: el APK ya no lleva datos de demostración de «Recuperar mis datos», archivos de depuración de
  Kotlin ni la ruta de la máquina donde se compiló (hallazgos SEG-MOV-006-01, 009-01 y 010-01 del pentest).

### Qué probar
1. Perfil → **Dispositivos y sesiones**: este teléfono aparece con «Actual». Entrar con la misma cuenta
   desde otro teléfono: la sesión anterior se cierra y aparece «¿Fuiste tú?».
2. **Sí, soy yo** confirma el aviso. **No soy yo** lleva a **Cambiar clave**. En el aviso de este mismo
   teléfono, **No soy yo** pide confirmar y cierra la sesión.
3. **Cerrar** en otra sesión activa: la cierra y la quita de la lista.
4. Cambiar la clave: debajo de **Cambiar clave** aparece «Última vez» con la fecha nueva.
5. **Calendario**: las obligaciones pasadas sin cumplir dicen «Vencido» en rojo. Se puede ir hasta doce
   meses atrás y no más.
6. Inicio → **De interés**: el botón de cada aviso tiene su propio texto.
7. Login → **Recuperar mis datos**: abre sin captcha. Repetir varias veces seguidas: el captcha aparece
   cuando el servidor lo pide.
8. «Recuperando tu cuenta SENIAT…» y el cambio a una empresa: no aparece ningún RIF.
9. Solo dev: entrar a una empresa → Facturación → **Certificado** → **Activar certificado de facturación
   electrónica**, y firmar una factura con la huella o el rostro de la persona.

### Problemas conocidos
- Los avisos nuevos de la bandeja todavía no llegan: el servidor aún no los envía.
- **Dispositivos y sesiones** no muestra ciudad ni historial de accesos: el servidor no los da.
- Siguen los problemas conocidos de 0.21.0 (32).

## [0.21.0+32] - 2026-11-26

Ambiente: dev (servidor de desarrollo, datos de prueba). Staging no recibe esta versión.
iOS: TestFlight, build 0.21.0 (32) en SeniatApp.
Android: `SeniatApp-dev-v0.21.0+32.apk`.

Sigue con la facturación electrónica encendida y la verificación de identidad de Apacuana, como 0.20.0
(31).

### Novedades
- **Bloqueo temporal del ingreso.** Tras 4 claves erradas seguidas con el mismo usuario aparece, sobre el
  formulario, «Cuenta bloqueada temporalmente» con una cuenta regresiva de 5 minutos, e **Iniciar
  sesión** queda deshabilitado aun con la clave correcta. El ingreso con huella o rostro sigue
  disponible. Pasa igual en los ingresos del alta.
- **Permisos por cargo en la empresa.** Con la sesión de una empresa, **Personas y accesos**, **Agregar
  sucursal** y **Actualizar RIF** ofrecen solo lo que permite el cargo de la persona: aprobar y rechazar
  solicitudes, invitar, cancelar invitaciones, administrar accesos y cambiar datos de la empresa. Quien
  no administra nada ve «Vista de solo lectura» y solo su propio acceso. Nadie ve botones sobre su propia
  solicitud.
- **Cambiar rol** en la ficha de un miembro: dar o quitar «Administra los accesos» y, si la relación se
  creó en la app, cambiar el cargo. La fila de quien administra dice «Administrador de accesos».
- **Facturación:** **Certificado** muestra un solo «Estado de la validación del certificado», y el acceso
  **Certificado** muestra ese estado debajo.

### Cambios
- Al pedir acceso a una empresa (**Vincular otra empresa** y el alta de empresa) solo se pide el cargo
  **Autorizado**, ya elegido. **Invitar** ofrece los cargos del socio al vocero, con **Autorizado**
  propuesto y un resumen de cada uno. Representante legal ya no se pide ni se ofrece en la app.
- Las solicitudes e invitaciones de representante legal anteriores solo se pueden rechazar.
- Los errores al aprobar, rechazar, invitar, cancelar o revocar salen en rojo.
- **Facturación:** la biometría de Apacuana ahora se llama **Verificar identidad** (la confirmación con
  huella o rostro al firmar sigue diciendo biometría). La hoja de revocación dice **Revocar el
  certificado**. El menú queda: Certificado, Mi catálogo, Mi código, Proforma, Factura y Libros.

### Qué probar
1. Login: 4 claves erradas con el mismo usuario → aviso con cuenta regresiva desde 5:00 e **Iniciar
   sesión** deshabilitado; con la clave correcta tampoco entra; con otro usuario sí. Al llegar a 0:00
   vuelve a dejar entrar (puede pedir captcha).
2. Lo mismo en el ingreso del alta de persona y de empresa.
3. Entrar a una empresa como representante legal, como socio y como autorizado: en **Personas y
   accesos** cada uno ve solo las acciones de su cargo; el autorizado ve «Vista de solo lectura».
   **Agregar sucursal** y **Actualizar RIF** aparecen solo con permiso.
4. **Vincular otra empresa**: llega con **Autorizado** elegido. **Invitar**: cargos con su resumen y
   **Autorizado** propuesto.
5. Ficha de un miembro → **Cambiar rol**: dar y quitar «Administra los accesos»; cambiar el cargo de
   alguien que entró por la app.
6. Facturación → **Certificado**: un solo estado y **Verificar identidad**; el menú en el orden nuevo.

### Problemas conocidos
- **Cambiar rol** y la marca de administrador de accesos dependen de un cambio de backend recién llegado
  a dev: si falla, el error sale en rojo con el texto del servidor.
- Si la aprobación reactivó un cargo que ya estaba registrado en el SENIAT, **Cambiar rol** ofrece
  cambiar el cargo y el servidor lo rechaza. Está pedido a backend.
- Si no se pueden leer los permisos de la empresa, sale «No pudimos revisar tus permisos en la empresa»
  con **Reintentar**, y mientras tanto no hay acciones de administración.
- Los accesos rápidos y las tareas del Inicio de empresa todavía no usan el cargo real.
- Siguen los problemas conocidos de 0.20.0 (31).

## [0.20.0+31] - 2026-11-26

Ambiente: dev (servidor de desarrollo, datos de prueba). Staging no recibe esta versión.
iOS: TestFlight, build 0.20.0 (31) en SeniatApp.
Android: `SeniatApp-dev-v0.20.0+31.apk`.

Sigue con la facturación electrónica encendida, como 0.19.0 (30), para las pruebas del equipo de
facturación.

### Novedades
- **Biometría del certificado del teléfono.** Después de enviar **Solicitar el certificado**, la app abre
  la biometría de Apacuana (servidor de pruebas de Apacuana). Si se corta, se retoma con **Completar la
  biometría** en **Certificado**.
- **Revocar certificado** ya funciona: pide el motivo y revoca los dos certificados ante el ente
  certificador.
- La factura (en pantalla y en el PDF) muestra la identificación y la dirección del SENIAT, centradas,
  entre la providencia y el rango de los números de control.

### Cambios
- En todas las pantallas del certificado, «fe de vida» ahora se llama **Biometría**, también en las
  observaciones del ente certificador.

### Qué probar
1. Facturación → **Certificado** → **Solicitar el certificado**: cédula, clave y envío. Al terminar se
   abre la biometría. Completarla y tocar **Actualizar estado**.
2. Cortar la biometría a la mitad, volver a **Certificado**: aparece «Te falta la biometría» con
   **Completar la biometría**, y desde ahí se termina.
3. Con el certificado activo, emitir una factura y una nota con la huella o el rostro del teléfono.
4. Abrir una factura nueva y **Descargar** el PDF: la dirección del SENIAT aparece centrada entre la
   providencia y el rango de control, igual que en la pantalla.
5. **Revocar certificado** solo con una cuenta de prueba acordada: no se puede deshacer y deja la cuenta
   sin poder firmar hasta pedir otro.

### Problemas conocidos
- La biometría usa el servidor de pruebas de Apacuana y necesita conexión a internet.
- **Libros** sale como «Próximamente» y las retenciones dicen «En construcción».
- **Reenviar al cliente** muestra el aviso, pero todavía no envía nada.
- En iOS no funciona el **Lector QR**. El QR de la web no abre la app desde la cámara del teléfono: usar
  el **Lector QR** de la app (Android) o **Solicitar el certificado**.
- Siguen los problemas conocidos de 0.19.0 (29).

## [0.19.0+30] - 2026-11-25

Ambiente: dev (servidor de desarrollo, datos de prueba). Staging no recibe esta versión.
iOS: TestFlight, build 0.19.0 (30) en SeniatApp.
Android: `SeniatApp-dev-v0.19.0+30.apk`.

Es la misma app de 0.19.0 (29) con la facturación electrónica encendida, para las pruebas del equipo de
facturación. Por eso conserva el número 0.19.0.

### Novedades
- **Facturación electrónica** visible en el Inicio de persona y de empresa, y **Facturas** en Servicios.
  Incluye **Factura**, **Proforma**, **Mi catálogo**, **Certificado**, **Mi código** y **Facturar con QR**.
- **Lector QR** junto a la campana (en iOS avisa que todavía no está disponible).

### Qué probar
1. Inicio → **Facturación electrónica**: cargan las facturas de la cuenta activa o el aviso para solicitar
   el certificado.
2. **Certificado** → **Solicitar el certificado**: foto de la cédula, clave de firma y envío.
   **Actualizar estado** consulta cómo va.
3. Con el certificado activo: **Factura** y **Proforma** de principio a fin, y **Convertir en factura**.
4. Abrir una factura emitida: **Descargar** en PDF y en XML, **Emitir nota de crédito** y **Emitir nota de
   débito**.
5. **Mi catálogo**: crear, editar y eliminar productos, secciones y combos, y usarlos en una factura.
6. **Mi código** en un teléfono y **Facturar con QR** en otro, que tiene que ser Android.
7. Cambiar entre persona y empresa: las facturas son las de la cuenta elegida.

### Problemas conocidos
- **Libros** sale como «Próximamente» y las retenciones dicen «En construcción».
- **Reenviar al cliente** muestra el aviso, pero todavía no envía nada.
- La fe de vida del certificado del teléfono y **Revocar certificado** no están disponibles en esta
  versión. En Android, una persona natural con huella o rostro registrados puede quedar con «Te falta la
  fe de vida» y sin poder firmar. En iOS y en las empresas se firma con la clave.
- En iOS no funciona el lector QR.
- El QR de la web no abre la app desde la cámara del teléfono: usar el **Lector QR** de la app (Android)
  o **Solicitar el certificado**.
- Siguen los problemas conocidos de 0.19.0 (29).

## [0.19.0+29] - 2026-11-25

Ambiente: dev (servidor de desarrollo, datos de prueba). Staging no recibe esta versión.
iOS: TestFlight, build 0.19.0 (29) en SeniatApp.
Android: `SeniatApp-dev-v0.19.0+29.apk`.

### Novedades
- **Nadie entra a una empresa sin activar.** Al elegir una empresa en **Cambiar de perfil**, en Perfil o
  desde un aviso, la app revisa primero si está activada. Si no lo está, muestra «Esta empresa no está
  activada» con **Activar ahora**, **No tengo la clave** y **Volver a mi perfil**.
- **Activar la empresa desde ahí.** **Activar ahora** pide el usuario y la clave de esa empresa. La puede
  activar quien los tenga, sin importar su cargo. La clave de otra empresa se rechaza.
- **No tengo la clave** explica que otra persona puede activarla y ofrece **Recuperar la clave de la
  empresa**.

### Cambios
- Al reabrir la app dentro de una empresa, se revisa que esté activada antes de mostrar el Inicio. Si no
  lo está, vuelve al perfil personal y muestra «Esta empresa no está activada».
- Si no se puede saber si la empresa está activada, no se entra: hay **Reintentar**. Al reabrir la app
  también hay **Volver a mi perfil** y **Cerrar sesión**.
- **Activar ahora** desde dentro de otra empresa vuelve primero al perfil personal.

### Correcciones
- **Activar esta empresa** con el usuario y la clave de la empresa ya no termina pidiendo acceso cuando la
  empresa no está activada y ya figura entre las empresas de la persona.

### Qué probar
Activar una empresa no se puede deshacer: usar solo empresas de prueba acordadas.
1. **Cambiar de perfil** → una empresa activada: entra como antes.
2. **Cambiar de perfil** → una empresa sin activar: sale «Esta empresa no está activada» con su RIF. No se
   ve ningún dato de la empresa.
3. Ahí, **Volver a mi perfil** lleva al Inicio personal, y **No tengo la clave** abre la explicación y
   permite ir a recuperar la clave de la empresa.
4. **Activar ahora** con el usuario y la clave de otra empresa: «Ese usuario es de otra empresa. Ingresa
   con el usuario y la clave de la empresa que quieres activar.»
5. **Activar ahora** con el usuario y la clave correctos: termina la activación y se puede entrar a la
   empresa. Al elegirla otra vez, entra directo.
6. Estando en una empresa activada, cambiar a una sin activar → **Activar ahora**: vuelve al perfil personal
   y pide el usuario y la clave.
7. Sin conexión, elegir una empresa a la que no se haya entrado en la sesión: da error con **Reintentar** y
   no entra. Al recuperar la conexión, **Reintentar** funciona.
8. Cerrar la app dentro de una empresa activada y abrirla: sigue en la empresa.
9. **Vincular otra empresa** con una empresa sin activar que ya figure entre las de la persona →
   **Activar esta empresa** con su usuario y clave: llega hasta el final sin pedir acceso.

### Problemas conocidos
- Las empresas que se usaban sin haberse activado ahora piden activarse antes de entrar. Es lo esperado.
- Si la empresa no aparece en el SAREN, la activación muestra el error del servidor.
- La activación completa de este flujo todavía no se probó contra el servidor de desarrollo.
- El servidor admite 30 revisiones de usuario por cédula en una hora. Pasado ese número no se muestra
  si está disponible, pero se puede crear la cuenta.
- La biometría no se puede probar en un simulador.
- El servicio nuevo de notificaciones puede no estar desplegado: pueden no funcionar el número de la
  campana, marcar como leído y los avisos en vivo.

## [0.18.0+28] - 2026-11-24

Ambiente: dev (servidor de desarrollo, datos de prueba). Staging no recibe esta versión.
iOS: TestFlight, build 0.18.0 (28) en SeniatApp.
Android: `SeniatApp-dev-v0.18.0+28.apk`.

### Novedades
- **Usuario disponible mientras se escribe.** En «Crea tu usuario y tu clave» de «Soy nuevo», cuando el
  usuario cumple las reglas la app revisa si está libre: «Revisando si está disponible» y después
  «Disponible». Si ya existe, lo dice debajo del campo y propone otros con «Prueba con:». Tocar una
  propuesta la escribe y la revisa.
- **Tres intentos por código.** El código que confirma el correo y el teléfono en «Soy nuevo», la
  reactivación y **Recuperar mis datos** admite tres intentos. La pantalla dice cuántos hay y cuántos
  quedan. Tras el tercer error hay que pedir otro.
- **Saltar verificación (solo desarrollo)** también está en **Recuperar mis datos**. Solo existe en
  este ambiente, para probar sin el SAIME.

### Cambios
- Un código vencido o sin intentos bloquea las casillas hasta pedir uno nuevo.
- Android: se actualizó el componente de la prueba de vida.

### Qué probar
1. «Soy nuevo» hasta «Crea tu usuario y tu clave»: escribir un usuario que ya exista. Aparece «Ese
   usuario ya existe. Prueba con otro.» y **Crear mi cuenta** queda deshabilitado.
2. Tocar una propuesta: se escribe, se revisa y dice «Disponible». Crear la cuenta y entrar con ese
   usuario.
3. Escribir un usuario con la cédula, con un guion o de menos de 6 caracteres: la regla que falta no
   se pone en verde, no se revisa si está disponible y no deja crear.
4. Sin conexión, escribir un usuario nuevo: no muestra si está disponible. Al recuperar la conexión,
   crear la cuenta funciona.
5. Código del correo o del teléfono: equivocarse dos veces («Te quedan 2 intentos», «Te queda 1
   intento») y escribir después el correcto: lo acepta sin pedir otro.
6. Equivocarse tres veces: las casillas se bloquean y hay que pedir un código nuevo.
7. Repetir 5 y 6 en la reactivación y en **Recuperar mis datos**.
8. **Recuperar mis datos** con una cédula ya inscrita: **Saltar verificación (solo desarrollo)** lleva
   a los datos sin abrir la cámara, y se puede terminar con una clave nueva.
9. Android, en un teléfono físico: la prueba de vida de «Soy nuevo» y de la reactivación.

### Problemas conocidos
- Al saltar la verificación no hay datos del SAIME: el nombre puede salir vacío y las propuestas de
  usuario se arman solo con lo que se escribió.
- El servidor admite 30 revisiones de usuario por cédula en una hora. Pasado ese número no se muestra
  si está disponible, pero se puede crear la cuenta.
- La biometría no se puede probar en un simulador.
- El servicio nuevo de notificaciones puede no estar desplegado: pueden no funcionar el número de la
  campana, marcar como leído y los avisos en vivo.
- **Activar esta empresa** con usuario y clave de la empresa puede terminar pidiendo acceso cuando el
  registro trae a la persona como no autorizada; por RIF y SAREN funciona completo.

## [0.17.0+27] - 2026-11-24

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.17.0 (27) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.17.0+27.apk` y `SeniatApp-staging-v0.17.0+27.apk`.

### Novedades
- **Código de verificación solo cuando hace falta.** El captcha ya no aparece al abrir el inicio de
  sesión, «¿Olvidaste tu contraseña?», «Soy nuevo» ni la reactivación. El servidor lo pide después de
  dos intentos sin completar, del mismo usuario o cédula o desde la misma conexión, durante unos 15
  minutos. Cuando hace falta en uno, aparece en los cuatro. **Recuperar mis datos** lo sigue pidiendo
  siempre.
- **Ingreso con biometría.** Se activa en Perfil → Biometría o en Seguridad, confirmando la clave, y
  al final de «Soy nuevo», de la recuperación y de la reactivación. Sirve también después de cerrar
  sesión, con **Ingresar con llave de acceso**, y la app la ofrece sola una vez al abrirse. Solo un
  teléfono por cuenta.

### Cambios
- **Biometría:** se desactiva si cambia la huella o el rostro del teléfono, si se cambia o recupera la
  clave, o si otra persona inicia sesión en ese teléfono. «Recordarme» ya no la controla.
- **Domicilios** (Perfil) muestra la dirección y «NO REGISTRADO» en mayúsculas.
- **Comprobante de RIF en pantalla:** cédula sin guion ni puntos, la misma unidad de adscripción del
  PDF y domicilio fiscal en mayúsculas.
- **Inicio:** el carrusel vuelve a mostrar la tarjeta «Sin informaciones» cuando no hay nada que
  publicar.

### Correcciones
- El teclado ya no tapa el campo de texto de las hojas inferiores (por ejemplo, el motivo de un
  rechazo).
- En «Soy nuevo», iniciar sesión con una cuenta distinta de la recién creada ya no termina en «Tu
  cuenta está lista».

### Qué probar
1. Inicio de sesión: al abrir no hay código de verificación y **Iniciar sesión** se habilita con
   usuario y clave. Entrar con datos correctos.
2. Fallar dos veces con un usuario de prueba inventado: aparece el código debajo de la contraseña.
   Escribir el código y entrar con datos correctos.
3. Justo después, abrir «¿Olvidaste tu contraseña?», «Soy nuevo» y la reactivación: los tres muestran
   el código. Volver a probar pasados 15 minutos sin intentos: ya no aparece.
4. **Recuperar mis datos:** el código aparece siempre.
5. Escribir mal el código: lo dice debajo y permite corregirlo.
6. Perfil → Biometría: activarla con la clave (probar también una clave incorrecta), cerrar sesión y
   entrar con **Ingresar con llave de acceso**. En un teléfono físico.
7. Cerrar la app y abrirla: se ofrece la biometría una vez. Cancelar deja el formulario sin error.
8. Cambiar la clave, o agregar una huella o un rostro en el teléfono: la biometría pide activarse otra
   vez.
9. Mi RIF y Perfil → Domicilios: revisar los textos en mayúsculas y la cédula sin guion.
10. Rechazar una solicitud de acceso de una empresa: el teclado no tapa el motivo.

### Problemas conocidos
- El código de verificación se pide a todos los que salen por la misma conexión: si un compañero falla
  dos veces en la misma red o VPN, puede aparecerle a todos.
- La biometría no se puede probar en un simulador.
- El servicio nuevo de notificaciones puede no estar desplegado: pueden no funcionar el número de la
  campana, marcar como leído y los avisos en vivo.
- **Activar esta empresa** con usuario y clave de la empresa puede terminar pidiendo acceso cuando el
  registro trae a la persona como no autorizada; por RIF y SAREN funciona completo.

## [0.16.0+26] - 2026-11-23

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.16.0 (26) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.16.0+26.apk` y `SeniatApp-staging-v0.16.0+26.apk`.

Esta versión lleva la app al diseño final del 21/11: muchas pantallas cambian de texto, orden o
lugar. Además, en una sesión real ya no se muestra ningún dato de ejemplo: lo que el servidor
todavía no envía se oculta.

### Novedades
- **Bienvenida.** La primera vez que se abre la app (y después de reinstalarla) aparece una
  bienvenida de cinco láminas con un teléfono animado. «Activar» lleva al inicio de sesión y abre la
  activación; «Ya tengo mi cuenta» va al inicio de sesión. Se puede ver otra vez con **Ver de nuevo
  qué cambia**.
- **¿Cómo has usado el SENIAT hasta hoy?** La tarjeta «Crea o reactiva tu cuenta digital», ahora
  arriba del formulario de ingreso, abre una sola pantalla con cuatro caminos: reactivar, registrarse,
  usuario de empresa y activar empresa. Reemplaza las pantallas de tipo de persona y situación. La
  ayuda ya no ofrece ver la bienvenida otra vez: está en esta pantalla.
- **Estado de cuenta.** Reemplaza «Mis pagos»: Transacciones y Compromisos (y No conciliados para
  empresas), cada uno con su resumen. Las transacciones van por mes con su total y los compromisos
  por vencimiento. Un filtro permite buscar, elegir varios impuestos (incluido IGTF) y un período de
  hasta un año. Cada fila abre su detalle.
- **Cambiar de perfil.** El avatar del encabezado abre una hoja inferior: el perfil personal arriba,
  las empresas con su cargo, buscador desde 6 empresas, «Solicitudes e invitaciones» con el número
  de pendientes y **Vincular otra empresa**.
- **Perfil → Mis empresas.** Perfil muestra las empresas de la persona (una tarjeta, o las tres
  primeras y **Ver todas**). La pantalla completa tiene buscador, filtro por cargo y una ficha por
  empresa con el cargo y la fecha «Desde».
- **Activar una empresa sin salir de la app.** En **Vincular otra empresa**, si el RIF es de una
  empresa que no está activada, aparece **Activar esta empresa**. La activación usa la persona de la
  sesión (no pide otra vez ingresar ni la cédula). Al terminar, la empresa aparece en Mis empresas y
  en Cambiar de perfil sin cerrar sesión.
- **Vincular otra empresa** muestra la razón social en «¿Es esta empresa?» y avisa si ya hay
  acceso, una solicitud pendiente o una invitación. Si ya hay acceso, ofrece **Ir a la empresa**.
- **Inicio.** Accesos rápidos nuevos: **Mis empresas** (persona con empresas), **Mi expediente** y
  **Personas y accesos** (empresa), y una tarjeta «Facturación electrónica · Próximamente». Al
  cambiar de pestaña con la barra aparece una flecha para **volver a donde estaba**.
- **Llamar al 0800-SENIAT-1** abre el marcador del teléfono; si el equipo no puede llamar, copia el
  número.
- **Oficinas del SENIAT.** En Ayuda, la validación asistida se reemplaza por la pantalla de oficinas.

### Cambios
- **Validación de rostro:** ya no hay que marcar la casilla de consentimiento; **Validar mi rostro**
  está habilitado desde el inicio.
- **Clave:** el carácter especial puede ser cualquiera (. @ # * …); ya no se exige uno de «_ * - +».
- **Domicilio fiscal:** los campos de texto se escriben en mayúsculas.
- **RIF sin guiones** en toda la app (J313371661). Los nombres de botones y opciones van en negrita,
  sin comillas.
- **Calendario:** abre en el primer compromiso sin vencer. Un día con obligaciones lista solo las
  suyas; los próximos aparecen siempre aparte, sin repetir. Las filas abren la cartelera.
- **Perfil:** sin Apariencia, Completitud ni «Gestión empresarial»; «Identidad verificada» según la
  cuenta. Seguridad ya no tiene «Verificar identidad». La biometría dice «huella o rostro».
- **Actualizar RIF:** «Nombre(s)», «Apellido(s)» y «Ciudad y estado».
- **Notificaciones:** cuatro interruptores de preferencias; **Activar** enciende todos;
  **Marcar como leída** cierra la hoja.
- **Mensajes emergentes:** nuevo aviso con colores por tipo, barra de tiempo que se detiene al
  tocarlo y, como máximo, dos a la vez.
- **Personas y accesos, solicitudes e invitaciones:** iniciales de la persona en cada fila, nombres de
  cargos del diseño y textos que dicen quién aprueba (la empresa o su representante legal). En
  Vincular, el cargo se elige entre Autorizado y Representante legal.
- **Ingreso del operador:** si el usuario no corresponde a la cédula, el mensaje sale debajo del
  campo de usuario.
- **«Cuenta bloqueada»** solo aparece cuando el servidor bloquea la cuenta, no después de cinco
  intentos contados por la app.
- **Se quitaron:** Declaraciones, Consultas públicas, el selector de perfiles a pantalla completa,
  la pantalla «Estado de la empresa», Firmas, el recordatorio en el detalle de una obligación, el chat
  y los «Reportar un problema» de Ayuda, y la tarjeta «Sin informaciones» del carrusel.
- **Sin datos de ejemplo:** el Inicio de persona ya no muestra la etiqueta «RIF activo»; el de empresa
  y el selector de perfiles ya no muestran personas, tareas, declaraciones ni etiquetas inventadas. Mis
  tareas en esta empresa solo lista tareas reales. Mi RIF, la cartelera y Perfil ya no rellenan con
  datos de ejemplo cuando falta un dato.

### Correcciones
- Los valores largos de las listas de datos ya no saltan a una línea alineada a la izquierda: se
  mantienen a la derecha, junto a su etiqueta.
- Los títulos de sección con enlace ya no se cortan a media pantalla.
- La recuperación de datos y el onboarding pendiente ya no anuncian pasos que no hacen (domicilio,
  clave nueva).

### Qué probar
1. Instalar desde cero: sale la bienvenida; recorrer las cinco láminas, probar **Activar** y
   **Ya tengo mi cuenta**. Cerrar y abrir: no vuelve a salir.
2. Inicio de sesión → **Crea o reactiva tu cuenta digital**: entrar a cada uno de los cuatro caminos
   y volver; **Ver de nuevo qué cambia** muestra la bienvenida.
3. Validación de rostro en cualquier camino: **Validar mi rostro** habilitado sin casilla.
4. Crear o cambiar la clave con un carácter especial distinto de «_ * - +» (por ejemplo «.» o «#»).
5. Inicio o Servicios → **Estado de cuenta**, como persona y como empresa: cambiar de vista, filtrar por impuestos
   y período, abrir un detalle.
6. Tocar el avatar del encabezado: hoja **Cambiar de perfil**; cambiar a una empresa y volver.
7. Perfil → Mis empresas → **Ver todas**: buscar, filtrar por cargo y abrir la ficha de una empresa.
8. **Vincular otra empresa** con: una empresa activada (sale la razón social), una ya vinculada
   (**Ir a la empresa**) y una sin activar (**Activar esta empresa** hasta el final; la empresa debe
   aparecer en Mis empresas sin cerrar sesión).
9. Inicio de persona y de empresa: accesos rápidos nuevos, «Facturación electrónica · Próximamente»
   deshabilitada y la flecha para volver tras cambiar de pestaña.
10. Calendario: abre en el próximo compromiso; tocar un día con obligaciones y uno vacío.
11. Perfil, Notificaciones y Ayuda: revisar que no quede nada de lo quitado, probar los interruptores
    y **Llamar al 0800-SENIAT-1**.
12. Comprobar que en ninguna pantalla aparezcan nombres, tareas o datos que no sean de la cuenta.

### Problemas conocidos
- El servicio nuevo de notificaciones todavía no está desplegado: pueden no funcionar el número de
  la campana, marcar como leído y los avisos en vivo.
- **Activar esta empresa** con usuario y clave de la empresa puede terminar pidiendo acceso cuando
  el registro trae a la persona como no autorizada; por RIF y SAREN funciona completo.
- Estado de cuenta todavía no tiene **Pagar por internet** ni descargar o compartir.
- Algunas secciones quedan vacías u ocultas hasta que el servidor envíe sus datos (por ejemplo, los
  videos de ayuda y las tareas por cargo de la empresa).

## [0.15.0+25] - 2026-11-18

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.15.0 (25) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.15.0+25.apk` y `SeniatApp-staging-v0.15.0+25.apk`.

### Novedades
- **Invitar usuarios a la empresa.** Empresa → Personas y accesos → «Invitar usuario» vuelve a
  estar habilitado: se escribe la cédula (V o E), se elige el cargo y se toca «Enviar invitación».
  El nombre de la persona aparece en «Invitación enviada». Si la cédula ya tiene acceso, ya está
  invitada o ya pidió acceso, la app lo dice sin enviar nada; si no tiene cuenta personal, sale «No
  encontramos una cuenta personal con esta cédula».
- **Invitaciones por aceptar.** En Personas y accesos se listan las invitaciones que la empresa
  envió y siguen sin respuesta, con «Cancelar» (pide confirmación). Si la persona ya la había
  respondido, sale «La invitación ya no estaba pendiente».
- **Responder una invitación desde la cuenta personal.** Perfil → Mis empresas → Solicitudes muestra
  «Invitaciones recibidas» con «Aceptar invitación» y «Rechazar invitación». Al aceptar, la empresa
  aparece en Mis empresas y en el selector de perfiles sin volver a ingresar. Para rechazar hay que
  escribir el motivo, que la empresa ve.
- **Invitación al ingresar por «La empresa ya tiene usuario».** Si la empresa invitó a esa cédula,
  en vez de la solicitud de acceso sale «Tienes una invitación de esta empresa» con el cargo
  ofrecido. «Aceptar invitación» sigue como una persona ya vinculada (activación o entrada a la
  empresa); «Rechazar invitación» pide el motivo y lleva al Inicio.
- **Solicitud aprobada sin volver a ingresar.** Cuando la empresa aprueba una solicitud de acceso,
  la empresa aparece en Mis empresas y en el selector de perfiles la próxima vez que se abren, sin
  cerrar sesión.
- **Vincular otra empresa.** Perfil → Mis empresas y el selector de perfiles vuelven a ofrecer
  «Vincular otra empresa»: se escribe el RIF (J o G), se confirma, se elige el cargo y se envía la
  solicitud, que queda en Solicitudes y se puede cancelar. Solo acepta empresas ya activadas en
  SeniatApp; las demás lo dicen en el campo del RIF. Si ya hay acceso, una solicitud pendiente o una
  invitación de esa empresa, la app lo avisa.

### Cambios
- **Invitar usuario** no tiene el paso «Verificar usuario» ni el campo de mensaje del diseño, y los
  cargos son los del registro del SENIAT (01 a 09), no los tres del diseño.
- **Vincular otra empresa** solo se ofrece en el perfil personal. Con la sesión de una empresa no
  aparece en el selector, y si se llega a la pantalla pide volver al perfil personal.
- **Centro de ayuda:** la respuesta sobre vincular otra empresa explica los pasos nuevos (RIF y
  cargo, aprobación de la empresa, solo empresas activadas).

### Correcciones
- Perfil → «Cambiar clave» ya no dice «Última vez: hace 3 meses»: era un dato de ejemplo (en dev).
- Perfil ya no muestra la barra de «Completitud» con un 87 % de ejemplo (en dev). Queda oculta hasta
  que el servidor envíe ese dato.

### Qué probar
1. Con la sesión de una empresa: Personas y accesos → «Invitar usuario» con la cédula de una persona
   que tiene cuenta y no está vinculada. Sale «Invitación enviada» con su nombre, y la invitación
   aparece en «Invitaciones por aceptar».
2. Invitar una cédula sin cuenta personal, una que ya tiene acceso y una ya invitada: cada una
   muestra su aviso y no se envía nada.
3. «Cancelar» una invitación por aceptar: sale de la lista y la persona ya no la ve.
4. Con la persona invitada, en su cuenta personal: Perfil → Mis empresas → Solicitudes → «Aceptar
   invitación». La empresa aparece en Mis empresas y en el selector sin cerrar sesión, y se puede
   entrar a ella.
5. Otra invitación: «Rechazar invitación» sin motivo no deja seguir; con motivo, sale de la lista.
6. Invitar a una persona y que ella entre por «La empresa ya tiene usuario» con esa empresa: sale
   «Tienes una invitación de esta empresa»; aceptarla sigue a la empresa, rechazarla lleva al Inicio.
7. Perfil → Mis empresas → «Vincular otra empresa» con el RIF de una empresa activada: elegir cargo y
   enviar; la solicitud aparece en Solicitudes. Con una empresa no activada, el campo lo dice.
8. Aprobar esa solicitud desde la empresa y volver a Mis empresas en la cuenta personal (sin cerrar
   sesión): la empresa aparece.
9. Perfil: «Cambiar clave» sin «Última vez» y sin barra de «Completitud».

### Problemas conocidos
- El servicio nuevo de notificaciones todavía no está desplegado: hasta entonces pueden no funcionar
  el número de la campana, marcar como leído, «Marcar todas», los filtros y los avisos en vivo.
- La persona invitada no recibe aviso de la invitación: la ve al abrir Mis empresas.
- El Centro de ayuda todavía no explica cómo invitar a un usuario.
- Si al aceptar una invitación falla la renovación de la sesión, la empresa aparece como «Activo»
  pero sin «Ir a la empresa» hasta el próximo ingreso.
- Las tareas por rol de «Mis tareas en esta empresa» siguen siendo de ejemplo; solo la de
  solicitudes de acceso es real.

## [0.14.0+24] - 2026-11-18

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.14.0 (24) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.14.0+24.apk` y `SeniatApp-staging-v0.14.0+24.apk`.

### Novedades
- **Centro de notificaciones completo.** Inicio → campana trae un buscador, «Sin leer» y «Filtros»
  por categoría. Abrir un aviso lo marca como leído, y «Marcar todas» los marca a todos. El detalle
  muestra la categoría, el origen y el detalle, con «Guardar comunicación» y, cuando la app tiene esa
  pantalla, «Ir a la pantalla» (una solicitud de acceso abre Personas y accesos en Solicitudes). Con
  la app abierta, los avisos nuevos y el número de la campana se actualizan solos.
- **Expediente societario real.** Empresa → Servicios → Expediente societario, que estaba
  deshabilitado, muestra los datos del SAREN: identificación registral, domicilio y actividad, y
  capital suscrito en bolívares.
- **Teléfono secundario.** Perfil → Editar perfil permite cambiar el teléfono secundario con un
  código por SMS al número nuevo. Si el número ya es el secundario o el principal, la app lo dice
  sin enviar el SMS.
- **Cada dato de contacto tiene su propia espera de 48 horas.** Después de cambiar el correo o un
  teléfono, ese dato queda bloqueado en Editar perfil con «Cambiaste datos hace poco. Podrás cambiar
  tu … desde el …» (hora de Caracas). Los demás se pueden cambiar.
- **Cancelar una solicitud de acceso.** En Perfil → Mis empresas → Solicitudes, y en la pantalla de
  solicitud pendiente, «Cancelar solicitud» pide confirmación y la retira: la empresa ya no la ve.
- **Registrar el domicilio fiscal.** Una cuenta sin domicilio fiscal ve en Domicilios «Domicilio no
  registrado» con «Registrar domicilio fiscal». Actualizar RIF deja seguir: el paso 2 empieza vacío
  y la confirmación muestra «No registrado» como valor anterior.
- **Comprobante RIF igual al de la web.** Título y nombre en mayúsculas (con SUCESIÓN o COMUNA
  delante cuando corresponde), domicilio en mayúsculas sin repetir el tipo, retención de 75 % o
  100 %, «No Especial» en condición y tipo de contribuyente, unidad de adscripción con su sede, y el
  número de exportador y las firmas personales cuando existen.
- **La empresa ya tiene usuario: el ingreso de la persona ya no exige estar vinculada.** Después
  de ingresar, una solicitud pendiente o rechazada muestra su pantalla con «Ir al inicio»; sin
  relación, abre la solicitud de acceso; vinculada, entra a la empresa o, si la empresa todavía no
  está activa en SeniatApp, pide de nuevo la clave de la empresa para activarla.
- **Camino B (empresa sin usuario):** después del ingreso de la persona, si la empresa ya está
  activa sale «Esta cuenta ya está activa»; si está registrada en el SENIAT pero sin activar, sale
  «Esta empresa ya está registrada en el SENIAT» con «Ingresar con el usuario de la empresa».
- **Recuperar mis datos y reactivar desde una empresa, sin captcha.** Si el trámite empieza desde
  el ingreso personal de una empresa, la pantalla de cédula no pide el captcha. Si pasó demasiado
  tiempo, lo vuelve a pedir.
- **Inicio sin pantalla en blanco.** Mientras carga, el Inicio muestra su forma en gris, y el
  carrusel guarda su lugar hasta que llegan las tarjetas.
- **«Cerrando sesión».** Al cerrar sesión, una pantalla con ese texto cubre la app hasta que aparece
  el ingreso.

### Cambios
- **Sesión abierta en otro teléfono:** ya no sale el mensaje del servidor de que hay una sesión
  activa. En el ingreso general y en el acceso empresarial sale «Ya tienes una sesión abierta»:
  «Continuar» cierra la otra sesión y entra; «Cancelar» no entra y renueva el captcha.
- **Completar el registro pendiente** (quien ingresa con la cuenta sin terminar): se abre sin
  captcha y ya no pide «Crea tu clave nueva», porque la clave con la que ingresó sigue sirviendo.
  Son cinco pasos.
- **Servicios** (persona y empresa): ya no aparecen «Consultas públicas» ni «Asesor tributario».
- **Personas y accesos:** «Invitar usuario» se ve deshabilitado y ya no está «Invitaciones por
  aceptar». El Centro de ayuda ya no explica cómo invitar.
- **Expediente societario:** solo trae los datos del SAREN. No tiene historial, ni los recuadros de
  RIF activo y solvencia, ni pestaña de documentos.
- **Editar perfil:** el aviso antes de enviar el código ya no dice que el cambio bloquea correo,
  teléfono y domicilio; dice que bloquea ese mismo dato y el domicilio.
- **La empresa ya tiene usuario (camino A):** «Tu cédula no está vinculada» se decide con las
  personas vinculadas a la empresa en el registro nuevo del SENIAT, no con la lista del SAREN. En el
  panel de la empresa, una cédula sin cuenta en el portal ve «Usuario no identificado», y una con el
  registro pendiente pasa directo a la reactivación, sin captcha ni pantallas intermedias.
- **Comprobante RIF:** ya no imprime el tipo de persona.

### Correcciones
- El comprobante RIF muestra el RIF sin guiones, como el de la web.
- En el ingreso, un captcha vencido se marca en el captcha y no como error general.
- En «Olvidé mi contraseña», un usuario que no existe dice que no se encontró, en vez de un error
  genérico.
- Al cambiar el domicilio fiscal, si el servidor no puede identificar quién hace el cambio, lo dice
  así, en vez de «tu cuenta no puede modificar».
- En el registro pendiente, un error después de ingresar un código ahora se muestra.

### Qué probar
1. Inicio → campana: buscar por texto, «Sin leer» y una categoría; abrir un aviso lo marca leído y
   baja el número; «Marcar todas» lo deja en cero; «Ir a la pantalla» abre la pantalla del aviso.
2. Con la campana abierta, generar un aviso (por ejemplo, una solicitud de acceso a la empresa):
   aparece sin recargar.
3. Empresa → Servicios → Expediente societario: muestra los datos de la empresa.
4. Perfil → Editar perfil → teléfono secundario: cambiarlo con el código por SMS. Después, ese dato
   queda bloqueado con la fecha en que se libera, y el correo sigue disponible.
5. Con una solicitud de acceso pendiente: Perfil → Mis empresas → Solicitudes → «Cancelar
   solicitud». Sale «Solicitud cancelada» y la empresa ya no la ve.
6. Con una cuenta sin domicilio fiscal: Domicilios → «Registrar domicilio fiscal», completar
   Actualizar RIF; el domicilio aparece registrado.
7. Credenciales → comprobante RIF: compararlo con el de la web para el mismo RIF.
8. Ingresar con un usuario que tiene la sesión abierta en otro teléfono: sale «Ya tienes una sesión
   abierta». «Cancelar» no entra; «Continuar» entra y el otro teléfono queda sin sesión.
9. Ingresar con una cuenta de registro pendiente: se completa sin captcha y sin crear clave nueva,
   y al terminar sigue en la app con la misma clave.
10. La empresa ya tiene usuario, con una persona vinculada, con una con solicitud pendiente y con
    una sin relación: cada una ve lo descrito en Novedades.
11. Camino B con una empresa ya activa y con una registrada sin activar.
12. Desde el ingreso personal de una empresa, «Recuperar mis datos»: la cédula no pide captcha.
13. La empresa ya tiene usuario (camino A), en el panel: una cédula sin cuenta ve «Usuario no
    identificado»; una con registro pendiente entra directo a la reactivación, sin captcha.
14. Perfil → «Cerrar sesión»: sale «Cerrando sesión» y después el ingreso, sin pantallas de error.

### Problemas conocidos
- El servicio nuevo de notificaciones todavía no está desplegado: hasta entonces pueden no funcionar
  el número de la campana, marcar como leído, «Marcar todas», los filtros y los avisos en vivo.
- En una cuenta vieja sin domicilio fiscal, el teléfono verificado durante la reactivación no se
  guarda (pendiente del servidor).
- Las tareas por rol de «Mis tareas en esta empresa» siguen siendo de ejemplo; solo la de
  solicitudes de acceso es real.

## [0.13.0+23] - 2026-11-16

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.13.0 (23) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.13.0+23.apk` y `SeniatApp-staging-v0.13.0+23.apk`.

### Novedades
- **Notificaciones reales.** La campana del Inicio abre los avisos del SENIAT para tu cuenta,
  agrupados por fecha (con «Anteriores» para lo de hace más de una semana). Los no leídos y el número
  de la campana salen del servidor. El filtro por categoría solo aparece cuando hay avisos de más de
  un tipo.
- **Tarjetas del Inicio reales.** El carrusel del Inicio, de persona y de empresa, muestra solo las
  tarjetas que manda el servidor, en su orden y con su texto. El botón aparece solo cuando la tarjeta
  lleva a algún lado. Si el servicio no está disponible sale «Resumen no disponible» con
  «Reintentar»; con cualquier otro error el carrusel no aparece y el resto del Inicio funciona.
- **Cartelera real.** La pestaña Cartelera muestra dos listas, para persona y para empresa: «Por
  pagar» (lo que vence en los próximos 30 días o venció en los últimos 30) y «Pagadas» (lo pagado en
  los últimos 30 días). Lo vencido dice «Vencida» y «Venció el …, hace N días». Si el calendario
  oficial no cubre los 30 días, un aviso lo dice. Tocar una pagada abre Mis pagos.
- **Establecimientos reales.** Empresa → Servicios → Establecimientos lista las direcciones de la
  empresa en el registro del SENIAT: «Sede principal» y «Sucursal, {ciudad}». «Agregar sucursal»
  registra una sucursal nueva con su dirección y un teléfono opcional; aparece enseguida en la lista.
  Solo la cuenta de la empresa o su representante legal pueden agregarla: a los demás la app les
  explica por qué no.
- **Tareas de la empresa.** Arriba de «Mis tareas en esta empresa» aparece, si hay, «N solicitudes de
  acceso por aprobar», que abre Personas y accesos. Debajo de la lista, el botón «Agregar sucursal».
- **Actividad y auditoría real.** Empresa → Servicios → Actividad y auditoría muestra el historial de
  la empresa: quién hizo qué («Aprobó una solicitud de relación: …»), el módulo y la fecha.
  «Cargar más» trae lo anterior.
- **Prueba de vida más rápida al repetir.** En «Soy nuevo» y «Ya tenía usuario», si el servidor
  pide otra captura porque la foto no sirvió, la cámara vuelve a abrir enseguida, sin los 30
  segundos de espera.

### Cambios
- **«Cerrar sesión» ahora cierra la sesión también en el servidor.** Después hay que entrar con
  usuario y clave, y volver a activar la huella o Face ID: el ingreso biométrico no sobrevive al
  cierre.
- **El servidor admite una sola sesión por usuario en el teléfono.** Si la sesión quedó abierta (por
  ejemplo, se borró la app sin cerrar sesión, o se entra desde otro teléfono), el ingreso muestra el
  mensaje del servidor de que ya hay una sesión activa.
- **Los mensajes de error son los del servidor**, tratando de «usted». La app conserva sus propios
  textos solo para usuario o clave incorrectos, captcha y cuenta bloqueada.
- **Inicio:** ya no salen los avisos de demostración, la próxima obligación armada con el calendario
  ni el aviso de solicitud pendiente. En el Inicio de empresa ya no está «Demo: cambiar de rol»; el
  rol se muestra siempre como administrador.
- **Notificaciones:** no hay «Marcar como leída» ni «Marcar todas», ni botón para ir a la pantalla
  del aviso, ni remitente: el servidor todavía no los ofrece.
- **Cartelera:** ya no están el resumen «Mi cartelera», el filtro por categoría ni las tarjetas
  anteriores.
- **Establecimientos:** el detalle ya no muestra la cartelera por establecimiento, y el alta no pide
  tipo, nombre ni fecha de inicio (el registro no los guarda).
- **Actividad y auditoría:** no muestra el rol de quien actuó ni el resultado (el servidor no los
  envía).

### Qué probar
1. Inicio → campana: se ven los avisos de la cuenta agrupados por fecha; el número de la campana
   coincide con los no leídos.
2. Inicio (persona y empresa): las tarjetas del carrusel son las del servidor; las que tienen botón
   abren su pantalla.
3. Cartelera (persona y empresa): «Por pagar» y «Pagadas» con datos de la cuenta; tocar una vencida
   abre su detalle y una pagada abre Mis pagos.
4. Empresa → Servicios → Establecimientos: aparece «Sede principal». Con la cuenta de la empresa o el
   representante legal, «Agregar sucursal» con una dirección: la sucursal aparece en la lista. Con
   otro rol, la app explica que no puede.
5. Empresa → «Mis tareas en esta empresa»: con solicitudes de acceso pendientes aparece «N
   solicitudes de acceso por aprobar» y abre Personas y accesos; al aprobar o rechazar, el número
   baja.
6. Empresa → Servicios → Actividad y auditoría: después de aprobar un acceso o agregar una sucursal,
   aparece en el historial. Con muchos movimientos, «Cargar más» trae los anteriores.
7. Perfil → «Cerrar sesión» y volver a entrar con usuario y clave: entra sin el aviso de sesión
   activa. La huella o Face ID hay que activarla de nuevo.
8. Con la sesión abierta en un teléfono, entrar con el mismo usuario en otro: sale el mensaje de
   sesión activa. Cerrar sesión en el primero y reintentar: entra.

### Problemas conocidos
- Las tareas por rol de «Mis tareas en esta empresa» siguen siendo de ejemplo; solo la de
  solicitudes de acceso es real.
- El servidor de dev empezó a servir estas pantallas el 16/11. Si en staging el servidor de QA de
  SENIAT todavía no las tiene, Notificaciones, Cartelera, Establecimientos y Actividad muestran un
  error o salen vacías, y el carrusel del Inicio no aparece.
- Si se cierra sesión sin conexión, el servidor no se entera: la sesión sigue abierta allá y la
  huella se conserva hasta el próximo cierre con conexión.

## [0.12.0+22] - 2026-11-13

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.12.0 (22) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.12.0+22.apk` y `SeniatApp-staging-v0.12.0+22.apk`.

### Novedades
- **«Recuperar mis datos» muestra tu usuario.** Después de la prueba de vida, «Tus datos» trae «Tu
  usuario» con el de siempre; al crear la clave aparece «Tu usuario es …» y el final lo muestra como
  «Usuario para ingresar».
- **La prueba de vida le dice al SENIAT desde qué recorrido se hace**: registro («Soy nuevo»),
  reactivación («Ya tenía usuario») o recuperación («Recuperar mis datos»). En pantalla no cambia
  nada, pero el servidor nuevo lo exige: con la versión anterior, la prueba de vida deja de iniciar
  en los tres recorridos en cuanto el servidor se actualice.

### Correcciones
- **«Recuperar mis datos», con el servidor actualizado:** después de la prueba de vida salía «La
  respuesta del servidor no tiene el formato esperado.» y no dejaba seguir. Ahora sigue a «Tus
  datos».

### Qué probar
1. «Crea o reactiva tu cuenta digital» → Persona natural → «Soy nuevo»: la prueba de vida abre la
   cámara, termina y sigue al correo.
2. «Crea o reactiva tu cuenta digital» → Persona natural → «Ya tenía usuario»: la prueba de vida
   abre la cámara, termina y sigue a «Tus datos».
3. Inicio de sesión → «Recuperar mis datos»: la prueba de vida termina y «Tus datos» muestra «Tu
   usuario» con el de la cuenta. Seguir con los códigos y la clave nueva: aparece «Tu usuario es …»,
   el final dice «Usuario para ingresar». Después de cerrar sesión, se entra con ese usuario y la
   clave nueva.

### Problemas conocidos
- En «Ya tenía usuario» todavía no aparece el usuario: el servidor aún no lo devuelve en ese
  recorrido.
- Si el servidor de un ambiente todavía no tiene la actualización de esta semana, «Recuperar mis
  datos» funciona igual pero no muestra el usuario.
- Mientras una cuenta esté dentro de las 48 horas de un cambio, «Recuperar mis datos» no puede
  guardar su domicilio: la persona entra con su clave nueva y lo cambia después.

## [0.11.0+21] - 2026-11-12

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.11.0 (21) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.11.0+21.apk` y `SeniatApp-staging-v0.11.0+21.apk`.

### Novedades
- **Ingreso con el usuario del SENIAT.** El inicio de sesión pide «Usuario» en vez de «RIF o
  usuario», con el encabezado nuevo («SeniatApp» y «La llave de tu formalización aduanera y
  tributaria»). Lo mismo en el acceso de la empresa (usuario de la empresa) y en el ingreso de quien
  la opera (usuario personal). El RIF ya no sirve para entrar ni se escribe solo en el campo.
- **«Soy nuevo» elige su usuario.** En «Crea tu usuario y tu clave» la persona escribe el usuario
  que quiere (de 6 a 20 letras minúsculas y números, sin su cédula ni su RIF). Si ya está tomado,
  la app lo dice al crear la cuenta y vuelve al campo.
- **«Olvidé mi contraseña» con el usuario.** El primer paso pide el usuario (el de la empresa, si es
  la clave de la empresa). Al elegir dónde recibir el código hay un enlace a «Recuperar mis datos»
  para quien ya no tiene ese correo ni ese teléfono, y el código se puede pegar con «Pega el
  código».
- **Al terminar, la app muestra el usuario.** Después de crear o cambiar la clave aparece «Una sola
  clave para la app y la web» con «Tu usuario es …», y el inicio de sesión queda con ese usuario
  escrito.
- **Avisos del Inicio por estado.** Cada aviso de los carruseles tiene su color y su etiqueta
  («Atención», «Por vencer», «Buenas noticias», «Para tu información»). Los carruseles se llaman «De
  interés» y «Tu empresa hoy».

### Cambios
- **La app tutea.** Todos los textos pasaron de «usted» a «tú» («Inicia sesión», «Verifica tu
  conexión…»).
- «Cree o reactive su cuenta digital» ahora es «Crea o reactiva tu cuenta digital». Las opciones ya
  no dicen cuánto tardan, «Ya tenía usuario del SENIAT» se acortó a «Ya tenía usuario» y la de la
  empresa dice «La empresa ya tiene un usuario creado».
- Ya no está «Enviar notificación de prueba» en las preferencias de notificaciones.

### Correcciones
- **«Recuperar mis datos» y «Ya tenía usuario», en staging:** al pedir el código del correo podía
  salir «Puede que el código haya llegado» y, aunque el correo llegara, ese código no servía. Ahora
  la app espera la respuesta del servidor.
- **«Recuperar mis datos», paso 6 (domicilio):** si la cuenta había cambiado sus datos en las
  últimas 48 horas, el servidor rechazaba el domicilio y la persona quedaba atrapada, porque la
  clave ya estaba guardada. Ahora, junto al mensaje con la fecha, «Continuar» se cambia por «Ir al
  inicio de sesión».
- **Activar una empresa con RIF asignado, «Esta cuenta ya está activa»:** «Volver» llevaba a la
  pantalla del RIF sin flecha atrás ni forma de salir. Ahora el RIF tiene su flecha. El botón
  principal decía «Iniciar sesión» aunque la persona ya había entrado: ahora dice «Ir al inicio» y
  la lleva al Inicio de la app.
- **Activar una empresa con RIF asignado, solicitar acceso:** quien no figura entre las personas de
  la empresa podía pedir acceso otra vez aunque ya tuviera una solicitud pendiente. Ahora ve «Tu
  solicitud está pendiente» con «Ir a mi inicio».

### Qué probar
1. Inicio de sesión: entrar con el usuario. Con el RIF en el campo no entra.
2. «Crea o reactiva tu cuenta digital» → Persona natural → «Soy nuevo» hasta «Crea tu usuario y tu
   clave»: con un usuario que ya existe, al crear la cuenta dice que está en uso y vuelve al campo;
   con uno libre, termina mostrando «Tu usuario es …».
3. «¿Olvidaste tu contraseña?»: identificar con el usuario, recibir el código, pegarlo con «Pega el
   código» y crear la clave. Al final se ve el usuario y el inicio de sesión queda con él escrito.
4. En ese recorrido, en «¿Dónde recibo el código?», tocar «Recuperar mis datos»: abre ese
   recorrido.
5. «Recuperar mis datos» con una cuenta que cambió su correo, teléfono o domicilio hace menos de 48
   horas, hasta el domicilio: sale el mensaje del servidor con la fecha y «Ir al inicio de sesión»,
   que lleva al inicio de sesión.
6. Persona jurídica → «Activar una empresa con RIF asignado», con una empresa que ya está activa:
   en «Esta cuenta ya está activa», «Volver» lleva al RIF y su flecha atrás sale del recorrido;
   «Ir al inicio» lleva al Inicio de la app.
7. El mismo recorrido con una persona que no figura en la empresa y que ya solicitó acceso: después
   de iniciar sesión sale «Tu solicitud está pendiente» y no deja pedir otra; «Ir a mi inicio»
   lleva al Inicio.
8. En staging, «Ya tenía usuario» o «Recuperar mis datos»: el código del correo llega y sirve,
   aunque tarde.
9. Inicio: los avisos tienen colores y etiquetas según su estado.

### Problemas conocidos
- En «Ya tenía usuario» y en «Recuperar mis datos» todavía no aparece «Tu usuario es …» al final:
  el servidor aún no devuelve el usuario en esos recorridos.
- Mientras una cuenta esté dentro de las 48 horas de un cambio, «Recuperar mis datos» no puede
  guardar su domicilio: la persona entra con su clave nueva y lo cambia después.

## [0.10.0+20] - 2026-11-12

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.10.0 (20) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.10.0+20.apk` y `SeniatApp-staging-v0.10.0+20.apk`.

### Novedades
- **Cambiar el correo y el teléfono desde Editar perfil.** En Perfil → Editar perfil, «Correo» y
  «Teléfono» ya se pueden tocar. Se escribe el dato nuevo, llega un código a ese dato (al correo
  nuevo o por SMS al teléfono nuevo) y, al escribir los seis dígitos, se guarda y vuelve a Editar
  perfil con «Correo actualizado» o «Teléfono actualizado».
- Antes de enviar el código, la pantalla avisa: «Después de este cambio no podrá cambiar su correo,
  su teléfono ni su domicilio durante 48 horas.»
- El teléfono que se cambia es el principal, el que recibe los SMS de la cuenta, y solo acepta un
  celular de 11 dígitos que empiece por 04.

### Cambios
- **Comprobante de RIF con el formato nuevo de la web.** El RIF sin guiones y en letra más gruesa,
  «Tipo de Contribuyente» y «Tipo de Persona», la condición con la frase de retención, la dirección
  con el tipo delante de cada parte y en el orden parroquia, municipio, ciudad y estado, y el pie
  «Aduanera y Tributaria». El archivo se llama `comprobante-rif-<RIF>.pdf`.
- La nota de Editar perfil ahora dice «El nombre, la cédula y el RIF vienen del SAIME y del SENIAT;
  no se cambian desde aquí.»

### Correcciones
- **Comprobante de RIF:** la fecha de nacimiento, el estado civil, la nacionalidad y el tipo de
  empresa salían con valores de ejemplo en dev y vacíos en staging. Ahora salen los de la cuenta.
- **«Ya tenía usuario del SENIAT», el onboarding pendiente y «Recuperar mis datos»:** al crear la
  clave podía aparecer «Confirme su correo y su teléfono antes de crear su clave» aunque se hubieran
  confirmado los dos. Ya no pasa, y si el servidor igual lo pide, la app vuelve a pedir solo el dato
  que falta.
- En esos mismos recorridos, a veces después de confirmar el correo la pantalla se quedaba en «Sus
  datos» sin pasar al teléfono. Ya no.
- **Sesión del proceso vencida:** pasados 30 minutos desde el captcha, cualquier paso se quedaba
  mostrando el error sin forma de seguir. Ahora vuelve a la cédula con un aviso, y el captcha de ahí
  abre un proceso nuevo.

### Qué probar
1. Perfil → Editar perfil: el correo y el teléfono son los de la cuenta. Tocar «Correo»: se ve la
   nota de 48 horas encima de «Enviar código».
2. Escribir el correo actual y enviar: dice «Ese ya es su correo actual.» y no envía nada.
3. Escribir un correo nuevo propio y enviar: llega un código a ese correo. Escribir un código
   equivocado: dice cuántos intentos quedan. Escribir el correcto: vuelve a Editar perfil con
   «Correo actualizado» y el correo nuevo.
4. Intentar otro cambio (correo o teléfono) enseguida: después de escribir el código, vuelve a
   Editar perfil con el mensaje del servidor que dice desde qué fecha y hora se puede volver a
   cambiar.
5. Con otra cuenta, tocar «Teléfono» y escribir un fijo (por ejemplo 0212…): no deja enviar y pide
   un celular que empiece por 04. Con un celular nuevo propio: llega el SMS, y con el código vuelve
   con «Teléfono actualizado».
6. Mi RIF → descargar el comprobante: compararlo con el de la web para la misma persona.
7. «Ya tenía usuario del SENIAT» completo, hasta crear la clave: no aparece «Confirme su correo y
   su teléfono».
8. En ese recorrido, esperar más de 30 minutos después del captcha y seguir: vuelve a la cédula con
   un aviso, y se puede empezar de nuevo.

### Problemas conocidos
- Cada cambio de correo, teléfono o domicilio bloquea los otros por 48 horas en esa cuenta. Para
  probar varios cambios hacen falta varias cuentas.
- El aviso de las 48 horas se ve siempre, porque la app no puede saber antes si la cuenta ya está
  bloqueada: el servidor recién lo dice al guardar, después de enviar el código.

## [0.9.0+19] - 2026-11-11

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.9.0 (19) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.9.0+19.apk` y `SeniatApp-staging-v0.9.0+19.apk`.
Staging no recibió la 0.8.0: lo que trae esa versión llega a staging con esta, y sus notas para QA
lo incluyen. «Saltar verificación» no existe en la app de staging. Staging salió el mismo día,
después del tag, desde el mismo commit.

### Novedades
- **«Saltar verificación (solo desarrollo)».** En «Validemos que es usted» aparece un botón que da
  la identidad por verificada sin abrir la cámara ni pasar por el SAIME, para probar sin depender
  de la prueba de vida. Está en el onboarding pendiente tras el inicio de sesión, en «Soy nuevo» y
  en «Ya tenía usuario del SENIAT». No pide marcar la casilla de consentimiento. Existe solo en la
  app de desarrollo: no llega a staging ni a producción.

### Cambios
- **El onboarding pendiente es ahora el mismo recorrido de «Ya tenía usuario del SENIAT».** Quien
  inicia sesión con su cuenta sin el onboarding hecho ve «Recuperando su cuenta», «Reactive su
  cuenta digital» y «Su cédula asociada a la cuenta» (la cédula de su cuenta, sin poder cambiarla, y
  el captcha). Después siguen la prueba de vida, «Es usted», el correo y el teléfono con código, la
  clave nueva, el domicilio fiscal, la huella y «Su cuenta está lista», que lleva al Inicio.
- Ya no aparecen en ese recorrido «Antes de empezar» con la lista de pasos, «Copia de cédula»,
  «Fotografía facial» ni «Revise su información». La clave nueva ahora va antes del domicilio.
- La flecha de «Reactive su cuenta digital» en ese recorrido cierra la sesión y vuelve al inicio de
  sesión, como la del recorrido anterior.
- Quien entra desde una empresa («La empresa ya tiene usuario del SENIAT» o la activación con el
  RIF) y no tiene su onboarding hecho hace el mismo recorrido; al terminar vuelve a la empresa.

### Qué probar
1. Iniciar sesión con una cuenta que no tenga el onboarding hecho: «Recuperando su cuenta» avanza
   sola a «Reactive su cuenta digital». «Empezar» muestra la cédula de la cuenta, fija, y el
   captcha. Escribir el captcha y validar.
2. En «Validemos que es usted», tocar «Saltar verificación (solo desarrollo)»: sigue a «Es usted»
   sin abrir la cámara. Completar el correo, el teléfono, la clave nueva, el domicilio y la huella
   hasta «Su cuenta está lista». «Ir al inicio» lleva al Inicio. Cerrar y abrir la app: entra al
   Inicio, no vuelve al onboarding.
3. En el mismo recorrido, tocar la flecha de «Reactive su cuenta digital»: cierra la sesión y
   vuelve al inicio de sesión.
4. «Soy nuevo» con una cédula sin cuenta: en «Validemos que es usted», «Saltar verificación»
   sigue a «¿Cuál es su correo?».
5. «Ya tenía usuario del SENIAT»: en «Validemos que es usted», «Saltar verificación» sigue a «Es
   usted».
6. Esperar más de 30 minutos después de validar el captcha y tocar «Saltar verificación»: se ve el
   mensaje del servidor debajo del botón y no avanza.
7. Persona jurídica, «La empresa ya tiene usuario del SENIAT», con una persona sin el onboarding
   hecho: después de su inicio de sesión hace el recorrido del punto 1 y al terminar vuelve a la
   empresa.

### Problemas conocidos
- «Recuperar mis datos» no tiene «Saltar verificación»: el servidor todavía no permite saltar la
  prueba de vida en ese recorrido.
- El onboarding pendiente sigue pidiendo el captcha y una clave nueva aunque la persona acaba de
  iniciar sesión: lo exige el servidor.

## [0.8.0+18] - 2026-11-11

Ambiente: dev (servidor de desarrollo, datos de prueba).
iOS: TestFlight, build 0.8.0 (18). Android: `SeniatApp-dev-v0.8.0+18.apk`.

### Novedades
- **«Persona jurídica» vuelve a estar habilitada.** En «Cree o reactive su cuenta digital» se puede
  activar una empresa por los dos caminos: «La empresa ya tiene usuario del SENIAT» (usuario y clave
  de la empresa, la cédula de quien ingresa y su inicio de sesión personal) y la activación con el
  RIF de la empresa. Los dos terminan en «Empresa activada». Si la persona todavía no tiene acceso a
  la empresa, la app ofrece «Solicite acceso», y el Inicio muestra el aviso de la solicitud pendiente
  hasta que la empresa la apruebe o la rechace.
- **Usuarios autorizados de la empresa, reales.** Dentro de la empresa, «Usuarios autorizados» lista
  a las personas con acceso y las solicitudes pendientes. Cualquiera que haya entrado a la empresa
  puede aprobar, rechazar y revocar. Nadie puede revocar su propio acceso.
- **Servicios de la empresa** con las mismas secciones que los de la persona, más «Empresa».
  «Accionistas y beneficiarios» muestra el representante legal y los accionistas registrados.
- **Cambiar clave con la clave actual.** Perfil → Seguridad → «Cambiar clave» pide la clave actual,
  la nueva y su confirmación, sin captcha ni código. Con la sesión cambiada a una empresa explica
  que la clave se cambia desde el perfil personal.
- **«Soy nuevo» pide «Sus datos personales»** después del teléfono: nombres, apellidos, fecha de
  nacimiento, sexo y estado civil.

### Cambios
- **El correo y el teléfono ya no se cambian desde la app.** «Editar perfil» los muestra sin
  permitir editarlos, y «Actualizar RIF» solo cambia el domicilio fiscal. Volverán cuando se pueda
  confirmar el dato nuevo con un código.
- En Perfil ya no están la foto, «Otras direcciones», el 2FA ni las sesiones. «Verificar identidad»
  aparece deshabilitada.
- Ya no existe la cartera fiscal (Documentos), ni sus accesos desde el Inicio, los avisos y
  «Resolver ahora». En Servicios, «Cartelera fiscal» abre la pestaña Cartelera y «Mi expediente»
  aparece deshabilitado. «Ayuda y comunicación» deja solo «Consultas públicas» y «Asesor
  tributario».
- «Mis empresas» ya no ofrece «Vincular otra empresa» ni muestra la invitación de demostración.
- En «Soy nuevo», una cédula que ya tiene cuenta ve «Usted ya tiene una cuenta» con «Iniciar
  sesión» (antes decía «Reactivar mi cuenta»).
- El campo del inicio de sesión acepta también el usuario del portal del SENIAT, además del RIF.
  Es provisional.

### Correcciones
- Al guardar el domicilio dos veces en menos de 48 horas, la app decía «Su domicilio cambió
  mientras lo editaba». Ahora muestra el mensaje del servidor, con la fecha en que se puede volver
  a modificar.

### Qué probar
1. «Cree o reactive su cuenta digital» → «Persona jurídica» → «La empresa ya tiene usuario del
   SENIAT»: usuario y clave de la empresa, cédula de quien ingresa e inicio de sesión personal,
   hasta «Empresa activada» y la entrada a la empresa. Con una persona sin acceso: «Solicite
   acceso», y en su Inicio el aviso de la solicitud pendiente.
2. «Persona jurídica» → activación con el RIF de la empresa, hasta «Empresa activada».
3. Dentro de la empresa → «Usuarios autorizados»: aprobar y rechazar una solicitud y revocar un
   acceso. En la fila propia aparece «No puede revocar su propio acceso.». La persona aprobada entra
   desde «Mis empresas»; a la rechazada se le quita el aviso.
4. Servicios de la empresa → «Accionistas y beneficiarios».
5. Perfil → Seguridad → «Cambiar clave»: con una clave actual equivocada aparece el error; con la
   correcta cambia. Cerrar sesión y entrar con la nueva.
6. «Soy nuevo» con una cédula sin cuenta: después del teléfono aparece «Sus datos personales»;
   seguir hasta «Su cuenta está lista». Con una cédula que ya tiene cuenta: «Usted ya tiene una
   cuenta» → «Iniciar sesión».
7. «Ya tenía usuario del SENIAT» cambiando el correo o el teléfono: después de «Cree su clave nueva»
   tiene que seguir al domicilio y terminar en «Su cuenta está lista». Si al guardar el domicilio
   aparece «Ya actualizó sus datos recientemente…», repórtenlo con la cédula usada.
8. Ingresar con una cuenta que tenga la actualización de datos pendiente: el correo y el teléfono se
   confirman con su código y el recorrido sigue hasta el final.
9. Perfil → «Actualizar RIF»: cambiar el domicilio. Repetirlo enseguida: aparece el mensaje con la
   fecha a partir de la cual se puede volver a modificar.

### Problemas conocidos
- Hay secciones de demostración: lo que se hace ahí no llega al servidor y casi todo se pierde al
  cerrar sesión. No hace falta reportar que no se guarde. Son: «Cuenta bloqueada» (tras cinco claves
  equivocadas), los avisos de «Para usted hoy» y el Centro de avisos, Mi cartelera, el asesor, las
  consultas y toda la Ayuda.
- En la empresa siguen siendo de demostración las tareas y las firmas. Declaraciones y pagos sí son
  reales.
- Una notificación push abre «No encontramos ese aviso».
- El certificado de cumplimiento no se puede abrir: la cartelera de demostración nunca llega al
  100 %.
- El tema oscuro aparece apagado.
- La prueba de vida necesita un teléfono físico.

## [0.7.0+17] - 2026-11-09

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.7.0 (17) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.7.0+17.apk` y `SeniatApp-staging-v0.7.0+17.apk`.

### Novedades
- **Diseño nuevo en toda la app.** Inicio de sesión, alta de la cuenta, Inicio, Servicios, Perfil y
  Ayuda tienen el diseño nuevo de SeniatApp. Al abrir, el logo se abre como una puerta sobre el
  inicio de sesión; abajo hay cinco pestañas: Inicio, Cartelera, Calendario, Servicios y Perfil.
- **Crear una cuenta nueva.** «Cree o reactive su cuenta digital» → «Persona natural» → «Soy nuevo,
  no tengo cuenta»: cédula (escaneada o escrita) y captcha, prueba de vida, correo y teléfono con su
  código, domicilio, «Revise sus datos», «Cree su clave», biometría y «Su cuenta está lista» con el
  RIF asignado. «Ir al inicio» entra sin pasar por el inicio de sesión. Con cédula E pregunta «¿Cuál
  es su nacionalidad?» antes del domicilio. Si la cédula ya tiene cuenta, aparece «Usted ya tiene
  una cuenta» con «Reactivar mi cuenta».
- **Reactivar una cuenta del SENIAT.** «Persona natural» → «Ya tenía usuario del SENIAT»: cédula y
  captcha, rostro, sus datos del padrón, códigos al correo y al teléfono, clave nueva, domicilio y
  biometría. «Ir al inicio» entra con la sesión abierta. Desde ahí el usuario para ingresar es el
  RIF.
- **«Recuperar mis datos»** en el inicio de sesión: con la cédula y el rostro se confirman el correo
  y el teléfono, se crea una clave nueva y se entra con la sesión abierta.
- **Calendario oficial.** La pestaña Calendario muestra las obligaciones del contribuyente según el
  calendario del SENIAT, con «Próximo», «Pendiente» o «Pagado» y el monto en IVA e ISLR estimada.
  El primer aviso del Inicio es la próxima obligación.
- **Ingreso con biometría.** Perfil → Seguridad → «Autenticación biométrica». Con ella activa, el
  inicio de sesión ofrece «Ingresar con llave de acceso».
- **Ayuda.** Perfil → «Centro de ayuda» (preguntas con buscador), «Ayuda y soporte», «Chat con un
  asesor», «Términos y privacidad», «Reportar un problema» y cita en «Oficinas del SENIAT». Son de
  demostración: ver Problemas conocidos.

### Cambios
- **«Persona jurídica» está deshabilitada.** En «Cree o reactive su cuenta digital» aparece atenuada,
  con «Disponible próximamente», y no hace nada al tocarla: por ahora solo se crea o reactiva la
  cuenta de persona natural. Activar una empresa (lo de la 0.6.0) no se prueba en esta versión.
- El inicio de sesión pide el RIF (V o E y 9 dígitos) y la clave, con el captcha debajo.
  «Cree o reactive su cuenta digital» reemplaza a la pantalla de bienvenida.
- «¿Olvidó su contraseña?» pide solo el RIF y el captcha. «Olvidé mi información» ya no existe: lo
  reemplaza «Recuperar mis datos».
- Una cuenta con la actualización de datos pendiente, al ingresar, pasa por cédula, rostro, códigos
  y «Cree su clave»: la clave tiene que ser nueva, distinta de la actual.
- La sesión se renueva sola antes de vencer.
- Ya no aparecen fiscalización ni facturación en ningún lado.

### Qué probar
1. Abrir la app: la puerta se abre sobre el inicio de sesión. Ingresar con RIF, clave y captcha:
   Inicio con las cinco pestañas. Con una clave equivocada, el error aparece bajo el campo;
   corregirla y volver a enviar entra.
2. «Cree o reactive su cuenta digital»: «Persona jurídica» atenuada, con «Disponible próximamente»,
   no hace nada. «Persona natural» sigue.
3. «Soy nuevo, no tengo cuenta» con una cédula sin cuenta, en un teléfono, hasta «Su cuenta está
   lista» → «Ir al inicio». Cerrar sesión y entrar con el RIF asignado y la clave creada.
4. «Soy nuevo» con una cédula que ya tiene cuenta: «Usted ya tiene una cuenta» → «Reactivar mi
   cuenta».
5. «Ya tenía usuario del SENIAT» con una cuenta vieja, hasta «Ir al inicio». Con una cédula ya
   reactivada: «Su cuenta ya está activa». Con una cédula sin cuenta: «No encontramos su cuenta».
6. Inicio de sesión → «Recuperar mis datos» hasta el final, y entrar después con la clave nueva.
7. Inicio de sesión → «¿Olvidó su contraseña?» → RIF y captcha → código → clave nueva → entrar con
   ella.
8. Calendario: con una cuenta que tenga obligaciones, abre en el mes de la próxima. Cambiar de mes y
   abrir un día.
9. Perfil: activar «Autenticación biométrica», cerrar sesión y entrar con «Ingresar con llave de
   acceso»; «Cambiar clave»; cambiar correo y teléfono en «Editar perfil»; descargar el comprobante
   de RIF en PDF.
10. Con una cuenta que tenga empresas vinculadas: tocar el avatar del Inicio, elegir la empresa y
    volver al perfil personal.

### Problemas conocidos
- Hay secciones de demostración: lo que se hace ahí no llega al servidor y casi todo se pierde al
  cerrar sesión. No hace falta reportar que no se guarde. Son: «Cuenta bloqueada» (tras cinco
  claves equivocadas), los avisos de «Para usted hoy» y el Centro de avisos, Mi cartelera,
  Documentos, el asesor, las consultas, toda la Ayuda, y en Perfil la foto, las otras direcciones,
  la verificación de identidad, el 2FA y las sesiones.
- En la empresa son de demostración los roles («Demo: cambiar de rol»), las tareas, las firmas,
  los usuarios autorizados, las invitaciones y «Vincular otra empresa». Declaraciones y pagos sí son
  reales.
- Una notificación push abre «No encontramos ese aviso».
- El certificado de cumplimiento no se puede abrir: la cartelera de demostración nunca llega al
  100 %.
- El tema oscuro aparece apagado.
- La prueba de vida necesita un teléfono físico.

## [0.6.1+16] - 2026-10-30

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.6.1 (16) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.6.1+16.apk` y `SeniatApp-staging-v0.6.1+16.apk`.

### Cambios
- «Olvidé mi contraseña» y «Cambiar clave» (Perfil) ya no piden preguntas de seguridad: la pantalla
  «Valida tu identidad» no aparece más, y después del código se pasa directo a «Crea tu nueva
  contraseña».
- Al terminar «Olvidé mi contraseña», el inicio de sesión aparece con el usuario ya escrito.
- En «Olvidé mi información» y «Olvidé mi contraseña», la cédula se escribe con su letra
  (V-12345678 o E-1234567). Sin la letra, la app muestra «Revisa el documento: por ejemplo
  V-12345678 o J-123456789.» y no avanza.

### Correcciones
- «Olvidé mi información» y «Olvidé mi contraseña» se detenían en el primer paso con «La cédula debe
  comenzar con V o E seguida de hasta 8 dígitos.», aunque la cédula estuviera bien escrita.
- «Olvidé mi contraseña» se trababa después de validar el código.

### Qué probar
1. Inicio de sesión → «Olvidé mi contraseña» → C.I. con su letra (por ejemplo V-12345678) y el
   código de la imagen → elegir correo o SMS → código → «Crea tu nueva contraseña» → «Contraseña
   actualizada» → «Volver al inicio de sesión»: el usuario aparece escrito. Entrar con la clave nueva.
2. Inicio de sesión → «Olvidé mi información» → C.I. con su letra → preguntas → código → la lista de
   usuarios.
3. En cualquiera de los dos, escribir la cédula sin letra (12345678): pide revisar el documento y no
   avanza.
4. Perfil → «Cambiar clave»: el mismo recorrido, sin preguntas, y termina con «Volver al perfil».

## [0.6.0+15] - 2026-10-30

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.6.0 (15) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.6.0+15.apk` y `SeniatApp-staging-v0.6.0+15.apk`.

### Novedades
- **Activar una empresa que ya tiene usuario SENIAT.** «La empresa ya tiene usuario SENIAT» pide el
  usuario y la clave del portal de la empresa, después la cédula de quien ingresa, su login personal
  y, si le falta, su onboarding de persona natural. Al terminar, la app asocia a la persona con la
  empresa y la activa sin más preguntas («Activando la empresa»), y muestra «¡Empresa activada!» con
  «RIF activo» y «Activado por». Si falta confirmar el correo o el celular de la persona, los pide
  antes de activar.
- **Inscribir y activar una empresa nueva con RIF.** «Activar una empresa nueva con RIF asignado»
  busca el RIF en SAREN, pide la cédula de quien ingresa (tiene que figurar entre las personas de la
  empresa en SAREN), su login personal y su onboarding. Después, por primera vez, muestra la
  empresa: «Datos de la empresa» con lo que trajo SAREN para completar (razón social, nombre
  comercial, correo, tipo y clase de sociedad y registro mercantil), «Dirección fiscal», «Actividad
  económica» hasta llegar al código CIIU y «Revisa antes de inscribir», con «Editar» en cada parte.
  «Inscribir empresa» espera la respuesta del SENIAT («Inscribiendo la empresa…», puede tardar hasta
  un minuto) y sigue a la activación y a «¡Empresa activada!».
- Si la empresa del RIF ya está en el registro del SENIAT, después del login personal la app lo dice
  («Esta empresa ya está inscrita») y ofrece ir a «La empresa ya tiene usuario SENIAT».
- Si la persona tarda más de 30 minutos entre el acceso de la empresa y la activación, la app pide
  otra vez solo la clave de la empresa y sigue donde estaba.

### Cambios
- «La empresa ya tiene usuario SENIAT» ya no usa el login con captcha: la primera pantalla es
  «Acceso de la empresa», con usuario y clave, sin captcha.
- «Activar una empresa nueva con RIF asignado» consulta SAREN de verdad, y la pantalla de la cédula
  ya no muestra el nombre de la empresa: solo «Empresa con RIF» y el RIF escrito. Una cédula que no
  está entre las personas de la empresa en SAREN no sigue, y una empresa sin personas en SAREN no
  deja seguir a nadie.
- Iniciar sesión con el usuario de una empresa siempre pregunta quién está ingresando (cédula y
  login personal), aunque la empresa ya esté activada.

### Qué probar
1. «Crear o activar mi cuenta digital» → persona jurídica → «La empresa ya tiene usuario SENIAT» →
   usuario y clave de la empresa → cédula de una persona → su usuario personal → su onboarding si le
   falta → «Activando la empresa» → «¡Empresa activada!» con el RIF y el nombre de la persona.
2. Lo mismo con una persona a la que le falta confirmar correo o celular: los pide y después activa.
3. En el paso 1, iniciar sesión con la cuenta de otra persona distinta de la cédula escrita: la
   rechaza con «Este usuario no corresponde a la cédula…».
4. «Activar una empresa nueva con RIF asignado» → RIF de una empresa no inscrita → cédula de una
   persona de esa empresa en SAREN → login personal → onboarding → datos, dirección, actividad y
   resumen → «Inscribir empresa» → «¡Empresa activada!». En el resumen, tocar «Editar» en cada
   parte: al continuar vuelve al resumen.
5. Con un RIF nuevo, escribir una cédula que no figura en SAREN para esa empresa: no deja seguir.
6. Con el RIF de una empresa que ya está inscrita: después del login personal aparece «Esta empresa
   ya está inscrita» y el botón lleva a «La empresa ya tiene usuario SENIAT».
7. Iniciar sesión, en el login normal, con el usuario de una empresa ya activada: pide cédula y
   login personal antes de entrar.

### Problemas conocidos
- Asociar y activar la empresa es real y no se deshace: usen empresas y personas de prueba
  reservadas para esto.
- «Ir a la empresa», en «¡Empresa activada!», todavía no entra a la empresa: la app avisa que no
  pudo cambiar de perfil y deja a la persona en su Inicio personal. Depende de un cambio del
  servidor que está pedido. Por lo mismo, una empresa recién inscrita por «Activar una empresa nueva
  con RIF asignado» todavía no puede entrar con su propio usuario.
- La primera vez que una persona vinculada por este flujo inicia sesión con el usuario de la empresa
  puede ser rechazada como «no asociada»; el segundo intento entra.

## [0.5.0+14] - 2026-10-26

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.5.0 (14) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.5.0+14.apk` y `SeniatApp-staging-v0.5.0+14.apk`.
Staging no recibió la 0.4.0: lo que trae esa versión llega a staging con esta, y sus notas para QA
lo incluyen.

### Novedades
- **Cambiar clave desde el Perfil.** Perfil → «Cambiar clave» abre «Cambiar contraseña», que
  funciona contra el servidor: el RIF de quien inició sesión ya viene escrito y no se puede cambiar,
  así que solo pide el captcha; después siguen el código por correo o SMS, dos preguntas y la clave
  nueva. Al terminar, «Volver al perfil» deja la sesión abierta. Si se cambió al perfil de una
  empresa, la clave que se cambia es la de la persona que inició sesión.
- **Comprobante de RIF igual al que se descarga.** «Datos personales y RIF» muestra el comprobante
  con el formato de la web del SENIAT, el mismo del PDF de «Descargar»: logo, fecha y número del
  comprobante, el RIF, fecha de inscripción y de última actualización, unidad de adscripción,
  domicilio fiscal, el QR de verificación con la firma autorizada, la condición IVA y la vigencia.
  El QR de la pantalla es el de verificación real.

### Cambios
- Perfil: por ahora no aparecen «Certificado electrónico», «Autenticación biométrica»,
  «Dispositivos autorizados», «Chat de soporte», «Preguntas frecuentes» ni «Reportar un problema».
  Quedan Datos personales y RIF, Domicilio fiscal, Empresas vinculadas (solo si las hay), Cambiar
  clave, Notificaciones y Centro de ayuda.
- Comprobante de RIF en pantalla: ya no muestra cédula, tipo de contribuyente, estado civil,
  nacimiento, nacionalidad, cierre fiscal, registro mercantil ni actividad económica, que el
  comprobante de la web no lleva. Un dato que el SENIAT no tiene ya no dice «No disponible»: no se
  muestra, ni su etiqueta.
- Empresa: Más ya no tiene «Personas y accesos», «Actividad y auditoría» ni «Trazabilidad
  empresarial», y el Inicio de la empresa ya no tiene «Personas y accesos» ni «Actividad reciente».
  Eran datos de demostración (mostraban cédulas inventadas como personas de la empresa).

### Correcciones
- En Android 15 o más nuevo, el último elemento de muchas listas quedaba tapado por la barra de
  navegación del sistema: Declaraciones, las pantallas de la empresa, Datos personales y RIF,
  Documentos, Notificaciones, Mis Pagos, Mi Cartelera y sus detalles, Domicilio fiscal, Empresas
  vinculadas, Consultas y Centro de ayuda. Ahora se puede llegar al final y verlo entero.

### Qué probar
1. Perfil → «Cambiar clave» → título «Cambiar contraseña» con el RIF escrito y bloqueado → captcha
   → correo o SMS → código → dos preguntas → clave nueva → «Volver al perfil»: la sesión sigue
   abierta. Cerrar sesión y entrar con la clave nueva.
2. Lo mismo después de cambiar al perfil de una empresa: el RIF escrito es el de la persona que
   inició sesión, no el de la empresa, y con la clave nueva esa persona vuelve a entrar.
3. Perfil → «Datos personales y RIF»: el comprobante en pantalla se ve como el PDF de «Descargar».
   Escanear el QR de la pantalla abre la verificación del SENIAT. Probar con letra grande del
   sistema.
4. Perfil y Más de la empresa: no aparecen las opciones quitadas (ver Cambios).
5. En un Android 15 o más nuevo con navegación por botones, bajar hasta el final en Mis Pagos, Mi
   Cartelera, Declaraciones, Notificaciones y las pantallas de Más de la empresa: el último elemento
   se ve entero, por encima de la barra.

### Problemas conocidos
- «Cambiar clave» manda códigos y cambia la clave de verdad: usen cuentas de prueba con un correo o
  un celular a los que tengan acceso. Tiene el mismo límite de 5 códigos por hora que las
  recuperaciones del login, sumando los tres.
- La clave nueva pide de 8 a 16 caracteres, con mayúscula, número y uno de `_ * - +`.
- En iPhone, en las preguntas y la clave nueva, deslizar desde el borde no vuelve atrás: hay que
  usar la flecha, que pregunta antes de salir.

## [0.4.0+13] - 2026-10-26

Ambiente: dev (servidor de desarrollo, datos de prueba).
iOS: TestFlight, build 0.4.0 (13). Android: `SeniatApp-dev-v0.4.0+13.apk`.

### Novedades
- **Recuperar el acceso desde el login.** En lugar de «¿Olvidaste tu clave?», el login tiene dos
  enlaces, y los dos funcionan contra el servidor:
  - «Olvidé mi información»: cédula o RIF y captcha, las preguntas registradas en el SENIAT, un
    código por correo o SMS y, al final, «Tus usuarios SENIAT». «Iniciar sesión con este usuario»
    vuelve al login con el usuario escrito; «Cambiar mi clave» le pone una clave nueva.
  - «Olvidé mi contraseña»: cédula o RIF y captcha, un código al correo o al celular registrados
    (se ven en parte, con asteriscos), dos preguntas y la clave nueva, con sus reglas a la vista
    mientras se escribe. Al final vuelve al login.
- **Inicio con datos reales**, en el perfil personal y en el de la empresa propia:
  - «Mi situación tributaria» / «Tu empresa hoy»: el vencimiento del comprobante RIF («RIF vigente
    hasta …» o «Tu comprobante RIF venció el …») y cuántos compromisos de pago hay pendientes o
    vencidos. Junto al RIF del encabezado dice «Vigente» o «Vencido».
  - «Mis próximas fechas» / «Próximas fechas»: los tres primeros compromisos de Mi Cartelera, con el
    monto y «Vencido» (en rojo) o «Pendiente» (en ámbar). Tocar uno abre su detalle.
  - «Mis declaraciones» / «Declaraciones»: las tres declaraciones presentadas más recientes del
    último año, con «Pago pendiente», «Pagada» o «Presentada», y lo que falta pagar, lo pagado o el
    crédito a favor.
- **Mis declaraciones:** «Ver todas» («Ver todo» en la empresa) abre la lista de las declaraciones
  presentadas, con filtros por fecha («Desde» / «Hasta») y por impuesto (Todas, IVA, ISLR,
  Retenciones). En la empresa también se llega desde Más → Declaraciones.
- **Comprobante de RIF en PDF:** en «Datos personales y RIF», «Descargar» arma el PDF con el formato
  del comprobante de la web del SENIAT, con su QR de verificación, y abre la hoja de compartir del
  teléfono. En iPhone se guarda con «Guardar en Archivos».

### Cambios
- Inicio personal: ya no aparece la tarjeta roja de fiscalización.
- Salieron del Inicio las líneas de demostración «1 documento personal por actualizar», «IVA julio
  vence el 05/08/2026», «Cartelera: 8 de 10 documentos al día» y «Firma pendiente — declaración
  IVA». Junto al RIF del encabezado ya no dice «Activo».
- Inicio de empresa: ya no están «Nueva declaración» ni «Revisar y firmar». Más → Declaraciones abre
  la lista real, sin «Nueva declaración» ni «Firmar y presentar». La app no presenta declaraciones,
  y la lista lo dice arriba.
- «Cambiar perfil» queda siempre al lado del nombre, también en teléfonos angostos: la línea del RIF
  se achica un poco para que entre. Solo baja a una segunda línea con la letra grande del sistema.
- Comprobante de RIF: «Clase IVA» y «Gerencia regional» salen ahora del SENIAT (antes eran de
  demostración); si el SENIAT no los tiene, dicen «No disponible». El logo del SENIAT va en azul
  sobre blanco, sin la franja azul de arriba.
- Perfil: ya no está el lápiz de «Editar perfil» del encabezado.

### Correcciones
- Mis Pagos mostraba como pagos de Bs. 0,00 las declaraciones sin monto a pagar, y también los
  créditos a favor. Ahora solo muestra pagos con monto.

### Qué probar
1. Login → «Olvidé mi contraseña» → C.I. + captcha → correo o SMS → código → dos preguntas → clave
   nueva → «Contraseña actualizada» → entrar con la clave nueva. Probar también «Reenviar código», y
   que la flecha atrás en las preguntas o en la clave nueva pregunte «¿Salir de la recuperación?».
2. Login → «Olvidé mi información» → C.I. + captcha → preguntas → código → «Tus usuarios SENIAT».
   «Iniciar sesión con este usuario» deja el usuario escrito en el login; «Cambiar mi clave» cambia
   la clave de ese usuario y se puede entrar con ella.
3. En cualquiera de los dos, un RIF de empresa (J, G o C) avisa que tiene que ir al canal asistido.
4. Inicio personal de una cuenta con declaraciones y compromisos: la tarjeta de situación, «Mis
   próximas fechas» (los mismos tres primeros que Mi Cartelera) y «Mis declaraciones». «Ver todas» →
   la lista, con los filtros de impuesto y de fecha.
5. Lo mismo con el usuario de una empresa: «Tu empresa hoy», «Próximas fechas», «Declaraciones» →
   «Ver todo», y Más → Declaraciones.
6. Mi RIF → «Descargar» → guardar o abrir el PDF: una hoja con los datos del comprobante y el QR.
7. Mis Pagos de esa misma cuenta: no aparecen pagos de Bs. 0,00.

### Problemas conocidos
- Las recuperaciones mandan códigos y cambian claves de verdad: usen cuentas de prueba con un correo
  o un celular a los que tengan acceso.
- Las dos recuperaciones piden claves distintas: «Cambiar mi clave» acepta de 8 a 10 minúsculas y
  números; «Olvidé mi contraseña» pide de 8 a 16, con mayúscula, número y uno de `_ * - +`. Así lo
  exige el servidor.
- Se pueden pedir 5 códigos por hora, sumando los dos flujos, y pedir uno en un flujo anula el que se
  pidió en el otro por el mismo medio.
- Si al SENIAT le falta alguno de los datos que se preguntan (por ejemplo, la zona postal), las
  preguntas de «Olvidé mi información» no se pueden acertar: usen otra cuenta.
- En iPhone, en las preguntas y la clave nueva de «Olvidé mi contraseña», deslizar desde el borde no
  vuelve atrás: hay que usar la flecha, que pregunta antes de salir.
- «Mis próximas fechas» muestra el monto donde iría la fecha: el servidor todavía no manda la fecha
  de vencimiento de los compromisos.
- «Mis declaraciones» trae solo las ya presentadas, no las que faltan por presentar, y no tiene
  detalle: las filas no se tocan. Van ordenadas por período, porque el servidor no dice cuándo se
  presentó cada una.
- El filtro de fechas de Mis declaraciones no filtra por período: en el último año pueden aparecer
  declaraciones de 2022 o 2023.
- Una declaración con pago pendiente puede salir dos veces en el Inicio: en «Mis declaraciones» y
  como compromiso en «Mis próximas fechas».
- Operando como una empresa vinculada (desde «Cambiar perfil»), la situación, las próximas fechas y
  las declaraciones siguen siendo de demostración.
- El QR del comprobante en pantalla todavía es de demostración; el del PDF es el real. En dev, el
  estado civil, la fecha de nacimiento, la nacionalidad y el tipo de sociedad de la pantalla también
  son de demostración: el servidor no los tiene, y el PDF no los incluye.

## [0.3.0+12] - 2026-10-23

Ambientes: dev (servidor de desarrollo, datos de prueba) y staging (servidor de QA de SENIAT).
iOS: TestFlight, build 0.3.0 (12) en SeniatApp y en SeniatApp Staging.
Android: `SeniatApp-dev-v0.3.0+12.apk` y `SeniatApp-staging-v0.3.0+12.apk`.

### Novedades
- **Primera versión en staging:** SeniatApp Staging se conecta al servidor de QA de SENIAT. Se
  instala junto a la de dev, sin reemplazarla, y solo funciona desde Venezuela o con la VPN.
- **«Activar una empresa nueva con RIF asignado»** sigue ahora como «La empresa ya tiene usuario
  SENIAT»: después de escribir la cédula en el panel, la persona inicia sesión con su propio
  usuario, contraseña y captcha. Si ya completó su registro, entra; si no, primero lo completa. Al
  final llega a su Inicio personal, porque la empresa todavía no queda inscrita.

### Cambios
- «Activar una empresa nueva con RIF asignado»: la tarjeta dice «Necesitas: RIF asignado · Usuario
  SENIAT personal · ~15 min» (antes, «Cédula representante»), y el botón del panel dice «Continuar
  con mi usuario personal» (antes, «Confirmar y continuar con mi correo»).
- Ese camino ya no abre el expediente de la empresa: no aparecen el resumen de activación, la
  tarjeta «RIF afectados» ni «¡Empresa activada!».
- El RIF de ese camino acepta cualquier número, y el panel muestra la empresa de demostración con el
  RIF escrito (antes, solo J-00000002-6).
- iOS: en un iPhone en español, los menús del sistema dentro de la app, como copiar y pegar, vuelven
  a salir en inglés. Las pantallas de la app siguen en español.

### Correcciones
- iOS: en un iPhone configurado en español, la app se cerraba apenas aparecía el óvalo de la prueba
  de vida. En inglés funcionaba.

### Qué probar
1. iPhone en español: hacer la prueba de vida en cualquier recorrido, por ejemplo «Ya tengo usuario
   SENIAT» con una cédula que no pasó SAIME. La cámara frontal abre y la captura termina sin que la
   app se cierre.
2. «Persona jurídica» → «Activar una empresa nueva con RIF asignado» → cualquier RIF → cédula en el
   panel → «Continuar con mi usuario personal» → usuario, contraseña y captcha de esa persona. Con su
   registro completo entra a su Inicio personal; sin él, completa el registro y al final llega a su
   Inicio personal.
3. En ese inicio de sesión, el usuario de una empresa y el de otra persona muestran su mensaje y la
   app se queda ahí. El de alguien que no está asociado a la empresa sí entra: en este camino no se
   revisa la asociación.
4. Staging: instalar SeniatApp Staging junto a la de dev y repetir el inicio de sesión y los
   registros con cuentas del servidor de QA de SENIAT.

### Problemas conocidos
- Staging solo funciona desde Venezuela o con la VPN: fuera de ahí la app abre, pero no conecta con
  el servidor.
- Staging es otro servidor: las cuentas y cédulas que usan en dev pueden no existir ahí.
- «Activar una empresa nueva con RIF asignado» todavía no consulta SAREN: cualquier RIF muestra la
  empresa de demostración, y la empresa no queda inscrita.
- Cada cédula admite 5 consultas por hora a la verificación de SAIME. Si se repite mucho la misma,
  la app puede volver a pedir la prueba de vida o mostrar un error de límite: usen otra cédula o
  esperen una hora.
- Empresa que ya tiene usuario: mientras el servidor no publique un dato pendiente, la app rechaza
  con «Este usuario no corresponde a la cédula…» a quien tenga un RIF que no se formó con su cédula.

## [0.2.0+11] - 2026-10-21

Ambiente: dev (servidor de desarrollo, datos de prueba).
iOS: TestFlight, build 0.2.0 (11). Android: `SeniatApp-dev-v0.2.0+11.apk`.

### Novedades
- **Empresa que ya tiene usuario SENIAT:** después de escribir la cédula en el panel, la persona que
  va a operar la empresa inicia sesión con su propio usuario, contraseña y captcha («Inicia sesión
  con tu usuario personal»). Si ya completó su registro, entra a la empresa; si no, primero hace su
  registro de persona natural y al terminar entra a la empresa.
- En ese inicio de sesión, la app rechaza con un mensaje el usuario de una empresa, el de otra
  persona y el de alguien que no está asociado a esa empresa. La sesión de la empresa queda igual.
  La cédula se compara solo por el número: no cuentan la letra ni los ceros a la izquierda.
- **Sin repetir la prueba de vida:** si la cédula ya pasó la verificación facial de SAIME, no se
  vuelve a abrir la cámara en el panel de la empresa, en «Ya tengo usuario SENIAT» ni en «Soy nuevo,
  no tengo cuenta SENIAT». En «Soy nuevo», «Confirma tus datos» llega con los datos de SAIME. En
  «Activar una empresa nueva con RIF asignado», después del correo va directo a abrir el expediente.
- **«Ya tengo usuario SENIAT»:** quien ya pasó SAIME sigue directo al correo. El resto hace la prueba
  de vida y, al volver, el trámite sigue solo («Estamos retomando tu trámite…»).
- **«Confirma tus datos»:** la fecha de nacimiento se elige en un calendario en vez de escribirse.

### Cambios
- En el panel de la empresa que ya tiene usuario, el botón ahora dice «Continuar con mi usuario
  personal» (antes, «Confirmar y continuar con mi correo»).
- «Ya tengo usuario SENIAT»: el captcha pasó de «Verifica que eres tú» a «Tu cédula asociada a la
  cuenta», y se pide una sola vez (antes, dos).
- Correo y teléfono se confirman en la misma pantalla: ya no aparecen «Correo verificado» ni
  «Teléfono verificado».
- «Soy nuevo»: al final, «Asignando tu RIF» es solo una pantalla de carga que sigue sola; ya no se
  muestra una pantalla con el RIF asignado.
- «Soy nuevo» con una cédula ya inscrita en el RIF y que ya pasó SAIME: se detiene en el primer paso
  con «Esta cédula ya está inscrita en el RIF…» y ofrece iniciar sesión, en vez de darse cuenta más
  adelante, al abrir el expediente.

### Correcciones
- En «Identidad validada» y las demás pantallas de resultado sin encabezado, la hora y los íconos de
  la barra de arriba se veían blancos sobre fondo claro.
- El aviso de «Tu cédula asociada a la cuenta» decía que el correo iba antes de la prueba de vida.
- «Soy nuevo»: en el inicio de sesión que sigue a crear el usuario, la flecha atrás volvía a la
  pantalla de usuario y contraseña, y el botón atrás de Android cerraba la app. Ahora los dos llevan
  a la bienvenida.
- Inicio: en teléfonos angostos (iPhone SE, mini, Android de 360) o con letra grande, «Cambiar
  perfil» bajaba a la izquierda. Ahora baja pero queda a la derecha, alineado con la campana.

### Qué probar
1. «Persona jurídica» → «La empresa ya tiene usuario SENIAT» → usuario de una empresa con la
   activación pendiente → cédula de la persona en el panel → «Continuar con mi usuario personal» →
   usuario, contraseña y captcha de esa persona. Con su registro completo, entra al Inicio de la
   empresa; sin él, hace su registro de persona natural y al final entra a la empresa.
2. En ese mismo inicio de sesión, probar con el usuario de la empresa, con el de otra persona y con
   el de alguien que no es de la empresa: cada uno muestra su mensaje y la app se queda ahí.
3. Con esa empresa ya activada, cerrar sesión y entrar directo con el usuario de la empresa: tiene
   que pedir la cédula en el panel, no ir al Inicio.
4. «Ya tengo usuario SENIAT» con una cédula que no pasó SAIME: el captcha aparece una sola vez, en
   «Tu cédula asociada a la cuenta», y el aviso nombra primero la prueba de vida. Al volver de la
   cámara, «Estamos retomando tu trámite…» sigue solo, y en «Identidad validada» se ven la hora y
   los íconos de arriba.
5. Con una cédula que ya pasó SAIME, entrar por el panel de la empresa, por «Ya tengo usuario SENIAT»
   y por «Soy nuevo»: ninguno tiene que abrir la cámara. En «Soy nuevo», «Confirma tus datos» tiene
   que llegar con los datos.
6. «Soy nuevo» con una cédula ya inscrita en el RIF y verificada: se detiene en el primer paso y
   ofrece iniciar sesión.
7. «Soy nuevo» de punta a punta: fecha de nacimiento con el calendario, correo y teléfono sin
   pantallas de «verificado», «Asignando tu RIF» sigue sola, y en el inicio de sesión de después la
   flecha atrás y el atrás de Android llevan a la bienvenida.
8. Inicio de una persona con empresas vinculadas, en un teléfono angosto o con letra grande:
   «Cambiar perfil» queda a la derecha.

### Problemas conocidos
- Cada cédula admite 5 consultas por hora a la verificación de SAIME. Si se repite mucho la misma,
  la app puede volver a pedir la prueba de vida o mostrar un error de límite: usen otra cédula o
  esperen una hora.
- Empresa que ya tiene usuario: mientras el servidor no publique un dato pendiente, la app rechaza
  con «Este usuario no corresponde a la cédula…» a quien tenga un RIF que no se formó con su cédula.
- «Activar una empresa nueva con RIF asignado» usa datos de empresa de demostración: todavía no
  consulta SAREN.

## [0.1.0+10] - 2026-10-19

Punto de partida del registro: es el build 10 que está en TestFlight. Se compiló con cambios que
todavía no estaban commiteados, así que su tag, `v0.1.0+10` en `58a9152`, es aproximado. No tiene
notas; lo que cambió desde acá se cuenta en la versión siguiente.
