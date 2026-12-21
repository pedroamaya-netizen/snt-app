import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Que camara usar.
enum CameraLens {
  /// La frontal. Prueba de vida y fotografia facial.
  front,

  /// La trasera. Copia de la cedula.
  back,
}

/// Motivo por el que la camara no pudo arrancar.
enum CameraFailure {
  /// El usuario no dio el permiso.
  permissionDenied,

  /// El dispositivo no tiene la camara pedida.
  noCamera,

  /// Cualquier otro fallo del hardware o del plugin.
  unknown,
}

/// Error al operar la camara.
class CameraFailureException implements Exception {
  /// Crea la excepcion.
  const CameraFailureException(this.failure);

  /// Motivo del fallo.
  final CameraFailure failure;

  @override
  String toString() => 'CameraFailureException($failure)';
}

/// Un cuadro de la camara, listo para el reconocimiento de texto.
///
/// Solo vive en memoria: leer una cedula no guarda ninguna imagen.
class CameraFrame {
  /// Crea el cuadro.
  const CameraFrame({
    required this.bytes,
    required this.width,
    required this.height,
    required this.bytesPerRow,
    required this.rotation,
  });

  /// Pixeles: BGRA8888 en iOS y NV21 en Android.
  final Uint8List bytes;

  /// Ancho en pixeles.
  final int width;

  /// Alto en pixeles.
  final int height;

  /// Bytes por fila.
  final int bytesPerRow;

  /// Grados que hay que rotar el cuadro para verlo derecho.
  final int rotation;
}

/// Acceso a la camara del dispositivo, detras de una interfaz.
///
/// Existe para que las tres pantallas de captura no hablen con el plugin
/// directamente. Eso habilita dos cosas que de otra forma no se pueden tener:
///
/// - **Tests.** Un widget test no tiene camara; con una implementacion falsa,
///   las pantallas de captura se pueden ejercitar igual.
/// - **Los botones "Simular fallo" y "Simular sin servicio"** que el diseno
///   pide en la pantalla de prueba de vida. Sin una abstraccion habria que
///   meter ramas de simulacion dentro de la pantalla, que es como los atajos de
///   demo terminan filtrandose a produccion.
///
/// [buildPreview] devuelve un `Widget` desde algo que no es un widget, lo cual
/// normalmente seria mala senal. Aca esta bien: la vista previa **es** una
/// texture nativa, y todo el proposito de esta clase es encapsular la parte
/// nativa.
abstract interface class CameraFacade {
  /// Prepara la camara. Lanza [CameraFailureException] si no se puede.
  ///
  /// Con [forFrames] entrega cuadros en el formato que pide
  /// [startFrames].
  Future<void> initialize(CameraLens lens, {bool forFrames = false});

  /// `true` cuando [buildPreview] y [takePicture] se pueden usar.
  bool get isReady;

  /// Vista previa en vivo.
  Widget buildPreview();

  /// Toma una foto y devuelve sus bytes.
  Future<Uint8List> takePicture();

  /// Entrega cuadros a [onFrame] hasta [stopFrames]. La camara tiene que
  /// haberse preparado con `forFrames`.
  Future<void> startFrames(ValueChanged<CameraFrame> onFrame);

  /// Deja de entregar cuadros.
  Future<void> stopFrames();

  /// Libera la camara. **Hay que llamarlo siempre**: una camara abierta sigue
  /// consumiendo bateria y bloquea a las otras apps.
  Future<void> dispose();
}

/// Implementacion sobre el paquete `camera`.
class PlatformCameraFacade implements CameraFacade {
  /// Crea la fachada.
  PlatformCameraFacade();

  CameraController? _controller;

  /// Grados por orientacion del dispositivo, para corregir el sensor.
  static const Map<DeviceOrientation, int> _deviceRotation = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  @override
  bool get isReady => _controller?.value.isInitialized ?? false;

  @override
  Future<void> initialize(CameraLens lens, {bool forFrames = false}) async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const CameraFailureException(CameraFailure.noCamera);
      }

      final wanted = lens == CameraLens.front
          ? CameraLensDirection.front
          : CameraLensDirection.back;

      // Si no existe la camara pedida se cae a la primera disponible: en una
      // tablet sin camara frontal, negarse a mostrar nada es peor que usar la
      // que hay.
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == wanted,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        // El audio se apaga explicitamente: ninguna de las tres capturas graba
        // video, y pedirlo activaria el permiso de microfono sin necesidad.
        enableAudio: false,
        imageFormatGroup: !forFrames
            ? null
            : Platform.isIOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.nv21,
      );
      await controller.initialize();
      _controller = controller;
    } on CameraException catch (e) {
      throw CameraFailureException(
        e.code == 'CameraAccessDenied'
            ? CameraFailure.permissionDenied
            : CameraFailure.unknown,
      );
    }
  }

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return CameraPreview(controller);
  }

  @override
  Future<Uint8List> takePicture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      throw const CameraFailureException(CameraFailure.unknown);
    }
    try {
      final file = await controller.takePicture();
      try {
        return await file.readAsBytes();
      } finally {
        // El plugin escribe la foto en la cache de la app y no la borra: sin
        // esto, la cedula quedaria en el telefono despues de enviarla.
        try {
          await File(file.path).delete();
        } on FileSystemException {
          // Ya no estaba: no hay nada que limpiar.
        }
      }
    } on CameraException {
      throw const CameraFailureException(CameraFailure.unknown);
    }
  }

  @override
  Future<void> startFrames(ValueChanged<CameraFrame> onFrame) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      throw const CameraFailureException(CameraFailure.unknown);
    }
    try {
      await controller.startImageStream(
        (image) => onFrame(_frameOf(image, controller)),
      );
    } on CameraException {
      throw const CameraFailureException(CameraFailure.unknown);
    }
  }

  @override
  Future<void> stopFrames() async {
    final controller = _controller;
    if (controller == null || !controller.value.isStreamingImages) return;
    await controller.stopImageStream();
  }

  CameraFrame _frameOf(CameraImage image, CameraController controller) {
    final sensor = controller.description.sensorOrientation;
    final device = _deviceRotation[controller.value.deviceOrientation] ?? 0;
    final rotation = Platform.isIOS ? sensor : (sensor - device + 360) % 360;
    if (image.planes.length == 1) {
      final plane = image.planes.single;
      return CameraFrame(
        bytes: plane.bytes,
        width: image.width,
        height: image.height,
        bytesPerRow: plane.bytesPerRow,
        rotation: rotation,
      );
    }
    // Android entrega tres planos aunque se pida NV21.
    return CameraFrame(
      bytes: nv21FromPlanes(image),
      width: image.width,
      height: image.height,
      bytesPerRow: image.width,
      rotation: rotation,
    );
  }

  /// Pasa YUV_420_888 (tres planos, con sus pasos de fila y de pixel) a NV21:
  /// el plano Y seguido de V y U intercalados.
  @visibleForTesting
  static Uint8List nv21FromPlanes(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final [luma, chromaU, chromaV] = image.planes;

    final out = Uint8List(width * height + width ~/ 2 * (height ~/ 2) * 2);
    var index = 0;
    final lumaStep = luma.bytesPerPixel ?? 1;
    for (var row = 0; row < height; row++) {
      final start = row * luma.bytesPerRow;
      for (var column = 0; column < width; column++) {
        out[index++] = luma.bytes[start + column * lumaStep];
      }
    }

    final uStep = chromaU.bytesPerPixel ?? 1;
    final vStep = chromaV.bytesPerPixel ?? 1;
    for (var row = 0; row < height ~/ 2; row++) {
      final uStart = row * chromaU.bytesPerRow;
      final vStart = row * chromaV.bytesPerRow;
      for (var column = 0; column < width ~/ 2; column++) {
        out[index++] = chromaV.bytes[vStart + column * vStep];
        out[index++] = chromaU.bytes[uStart + column * uStep];
      }
    }
    return out;
  }

  @override
  Future<void> dispose() async {
    await _controller?.dispose();
    _controller = null;
  }
}

/// Camara falsa, para tests y para el modo demo del flavor `dev`.
///
/// No toca hardware: dibuja un rectangulo y devuelve unos bytes fijos. Los
/// bytes son un PNG de 1x1 valido y no una lista arbitraria, para que cualquier
/// cosa que despues intente decodificar la imagen no explote.
class FakeCameraFacade implements CameraFacade {
  /// Crea la camara falsa.
  ///
  /// Con [failOnInitialize] simula un dispositivo que niega el permiso, que es
  /// lo que permite revisar el camino de error sin tener que denegarlo a mano
  /// en un telefono.
  FakeCameraFacade({this.failOnInitialize});

  /// Si esta presente, [initialize] lanza con este motivo.
  final CameraFailure? failOnInitialize;

  bool _ready = false;

  /// PNG de 1x1 transparente. Es la imagen valida mas chica que existe.
  static final _onePixelPng = Uint8List.fromList([
    137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, //
    0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, //
    0, 0, 0, 10, 73, 68, 65, 84, 120, 156, 99, 0, 1, 0, 0, 5, //
    0, 1, 13, 10, 45, 180, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
  ]);

  @override
  bool get isReady => _ready;

  @override
  Future<void> initialize(CameraLens lens, {bool forFrames = false}) async {
    if (failOnInitialize != null) {
      throw CameraFailureException(failOnInitialize!);
    }
    _ready = true;
  }

  @override
  Widget buildPreview() => const ColoredBox(
    color: AppColors.overlayDark,
    child: Center(
      child: AppIcon(
        LucideIcons.camera,
        color: AppColors.textOnDarkMuted,
        size: 48,
      ),
    ),
  );

  @override
  Future<Uint8List> takePicture() async => _onePixelPng;

  ValueChanged<CameraFrame>? _onFrame;

  /// `true` si esta entregando cuadros.
  bool get isStreaming => _onFrame != null;

  /// Entrega un cuadro vacio, como si la camara hubiera capturado uno.
  void emitFrame() => _onFrame?.call(
    CameraFrame(
      bytes: Uint8List(0),
      width: 1,
      height: 1,
      bytesPerRow: 1,
      rotation: 0,
    ),
  );

  @override
  Future<void> startFrames(ValueChanged<CameraFrame> onFrame) async =>
      _onFrame = onFrame;

  @override
  Future<void> stopFrames() async => _onFrame = null;

  @override
  Future<void> dispose() async => _ready = false;
}
