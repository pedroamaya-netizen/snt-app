import 'dart:convert';
import 'dart:io';

/// Lee `test/fixtures/<path>` y lo decodifica: un `Map` o una `List`.
///
/// Las fixtures son respuestas reales del mock local; los tests corren con la
/// raiz del paquete como directorio de trabajo.
dynamic fixture(String path) =>
    jsonDecode(File('test/fixtures/$path').readAsStringSync());
