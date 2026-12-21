import 'package:flutter/foundation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';

/// Tema de un video de ayuda, en el orden en que se usa la app.
enum HelpVideoTopic {
  /// Entrar y la cuenta.
  account('Tu cuenta'),

  /// El RIF y lo que se debe.
  rif('RIF y obligaciones'),

  /// Las empresas.
  companies('Empresas');

  const HelpVideoTopic(this.label);

  /// Nombre del tema en los filtros y las secciones.
  final String label;

  /// El tema de [name] (`?tema=`), o `null`.
  static HelpVideoTopic? byName(String? name) =>
      values.where((topic) => topic.name == name).firstOrNull;
}

/// Un video de ayuda: el `VideoAyuda` del diseno del 21/11 (`ayuda.tsx`).
///
/// Los videos todavia no llegaron. Pueden venir como [url] (lo mas probable,
/// segun Ezequiel el 2026-11-23) o como archivo de la app ([assetPath]):
/// el reproductor prueba en ese orden y, sin ninguno, simula el video con
/// los [steps] (como el prototipo). Los pasos usan la marca `**…**` para los
/// botones.
@immutable
class HelpVideo {
  /// Crea el video.
  const HelpVideo({
    required this.id,
    required this.title,
    required this.duration,
    required this.icon,
    required this.topic,
    required this.steps,
    this.featured = false,
    this.keywords = '',
    this.url,
  });

  /// Identificador: el nombre del archivo y la ruta.
  final String id;

  /// Titulo.
  final String title;

  /// Duracion del video del diseno.
  final Duration duration;

  /// Icono de la miniatura.
  final AppIconData icon;

  /// Tema en «Videos de ayuda».
  final HelpVideoTopic topic;

  /// Los titulares de cada escena.
  final List<String> steps;

  /// Si va tambien en la fila «Aprende en un minuto».
  final bool featured;

  /// Otras palabras para el buscador.
  final String keywords;

  /// Donde se reproduce, si el video esta publicado. Solo `https`: iOS (sin
  /// excepciones de ATS) y Android (sin trafico en claro) no abren otra
  /// cosa. `null` mientras no haya URL.
  final Uri? url;

  /// Donde va el archivo, si llega.
  String get assetPath => 'assets/videos/ayuda/ayuda-$id.mp4';
}

/// `m:ss`, como el diseno (`0:29`).
String formatVideoTime(Duration value) {
  final seconds = value.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Los videos que se pueden ver: los que tienen [HelpVideo.url].
///
/// Sin video no se muestra nada: la app no simula un video que no existe
/// (decision de Ezequiel, 2026-11-23). Hoy no llego ninguno, asi que la
/// lista esta vacia y Perfil y el Centro de ayuda no muestran la fila.
List<HelpVideo> get availableHelpVideos =>
    debugAvailableHelpVideos ??
    // DEMO (rama demo-web, NO SUBIR): en la demo local se ofrecen todos con
    // el titulo y la duracion de la app oficial; el reproductor los simula.
    (AppConfig.useFakeAuth
        ? [for (final video in helpVideos) _demoVideo(video)]
        : null) ??
    [
      for (final video in helpVideos)
        if (video.url case final url? when url.isScheme('https')) video,
    ];

/// Reemplaza [availableHelpVideos] en los tests que necesitan videos que
/// ver. `null` vuelve al comportamiento real.
@visibleForTesting
List<HelpVideo>? debugAvailableHelpVideos;

/// El video de [id] si se puede ver, o `null`.
HelpVideo? helpVideoById(String id) =>
    availableHelpVideos.where((video) => video.id == id).firstOrNull;

/// Titulo y segundos de la app oficial (prototipo de Vercel) para la demo.
const _demoCatalog = <String, (String, int)>{
  'usuario': ('Usa tu usuario del SENIAT', 26),
  'registro': ('Activa tu cuenta', 34),
  'reactivar': ('Reactiva tu cuenta', 34),
  'clave': ('Recupera tu contraseña', 30),
  'datos': ('Recupera tus datos', 33),
  'biometria': ('Activa tu rostro o tu huella', 23),
  'rif': ('Descarga tu RIF', 19),
  'empresa': ('Cambia a tu empresa', 20),
};

HelpVideo _demoVideo(HelpVideo video) {
  final demo = _demoCatalog[video.id];
  if (demo == null) return video;
  return HelpVideo(
    id: video.id,
    title: demo.$1,
    duration: Duration(seconds: demo.$2),
    icon: video.icon,
    topic: video.topic,
    steps: video.steps,
    featured: video.featured,
    keywords: video.keywords,
  );
}

Duration _s(double seconds) => Duration(milliseconds: (seconds * 1000).round());

/// Los videos del diseno del 21/11 que dicen lo que hace la app.
///
/// Fuera, a proposito (ver `docs/features/support.md`): `soporte` (el chat
/// esta apagado), `pagos` («Mis pagos» paso a Estado de cuenta y DECISIONES
/// §9 dice que se rehace) y los de Facturacion y Fiscalizacion, apagadas.
/// Algunos pasos cambian respecto del diseno para no prometer lo que la app
/// no hace: Actualizar RIF y el domicilio escriben directo (no hay solicitud
/// que se verifique), Recuperar mis datos ya no pide el domicilio, la
/// cartelera de la persona es «Por pagar / Pagadas», el punto del
/// calendario es azul y una solicitud de acceso la aprueba la empresa.
final helpVideos = <HelpVideo>[
  HelpVideo(
    id: 'usuario',
    title: 'Tu usuario del SENIAT',
    duration: _s(29.1),
    topic: HelpVideoTopic.account,
    featured: true,
    keywords: 'ingresar entrar login nombre de usuario',
    icon: LucideIcons.user,
    steps: const [
      'Para entrar, usa tu usuario del SENIAT y tu clave.',
      'Si ya tenías cuenta, es tu usuario de siempre.',
      'Si eres nuevo, lo creas al registrarte.',
      'Si no lo recuerdas, toca **Recuperar mis datos**.',
      'Con el mismo usuario y clave entras al portal web.',
    ],
  ),
  HelpVideo(
    id: 'registro',
    title: 'Activar tu cuenta por primera vez',
    duration: _s(33.6),
    topic: HelpVideoTopic.account,
    featured: true,
    keywords:
        'registrarme crear cuenta nueva nuevo usuario clave cédula rostro',
    icon: LucideIcons.userPlus,
    steps: const [
      'Toca **Activa tu cuenta**.',
      'Escribe tu cédula y toca **Continuar**.',
      'Confirma que eres tú con tu rostro.',
      'La app te dice que vas a crear tu cuenta.',
      'Confirma tu correo y tu teléfono con un código.',
      'Crea tu usuario y tu clave.',
      'Listo: tu cuenta está activa y ves tu usuario.',
    ],
  ),
  HelpVideo(
    id: 'reactivar',
    title: 'Ya tenía usuario del SENIAT',
    duration: _s(34.2),
    topic: HelpVideoTopic.account,
    keywords: 'reactivar cuenta usuario anterior ya tenía cuenta',
    icon: LucideIcons.userRoundCheck,
    steps: const [
      'Toca **Activa tu cuenta**.',
      'Escribe tu cédula y toca **Continuar**.',
      'Confirma que eres tú con tu rostro.',
      'Aquí ves tu usuario de siempre.',
      'Confirma tu correo y tu teléfono con un código.',
      'Crea tu clave nueva: sirve para la app y el portal web.',
      'Listo: entras con tu usuario de siempre.',
    ],
  ),
  HelpVideo(
    id: 'clave',
    title: 'Olvidé mi contraseña',
    duration: _s(31.3),
    topic: HelpVideoTopic.account,
    featured: true,
    keywords: 'contraseña olvidé recuperar clave código',
    icon: LucideIcons.keyRound,
    steps: const [
      'Toca **¿Olvidaste tu contraseña?**.',
      'Escribe tu usuario y toca **Buscar**.',
      'Elige dónde recibir el código: correo o SMS.',
      'Escribe el código de 6 dígitos.',
      'Crea tu clave nueva de 8 a 16 caracteres.',
      'Listo: ya entras con tu clave nueva.',
    ],
  ),
  HelpVideo(
    id: 'datos',
    title: 'Recuperar mis datos',
    duration: _s(34.1),
    topic: HelpVideoTopic.account,
    featured: true,
    keywords: 'olvidé usuario correo teléfono cédula rostro',
    icon: LucideIcons.userRoundSearch,
    steps: const [
      'En el inicio, toca **Recuperar mis datos**.',
      'Escanea tu cédula o escribe el número.',
      'Valida tu identidad con tu rostro.',
      'Confirma tu correo y tu teléfono con un código.',
      'Crea tu clave nueva.',
      'Listo: aquí ves tu usuario para entrar.',
    ],
  ),
  HelpVideo(
    id: 'biometria',
    title: 'Entrar con huella o rostro',
    duration: _s(21.1),
    topic: HelpVideoTopic.account,
    featured: true,
    keywords: 'huella rostro face id biometría seguridad',
    icon: LucideIcons.fingerprint,
    steps: const [
      'En Perfil, toca **Autenticación biométrica**.',
      'Toca **Activar biometría** y confirma con tu huella o tu rostro.',
      'Listo: la próxima vez entras con tu huella o tu rostro.',
    ],
  ),
  HelpVideo(
    id: 'cambiar-clave',
    title: 'Cambiar tu clave',
    duration: _s(29.9),
    topic: HelpVideoTopic.account,
    keywords: 'contraseña cambiar clave seguridad',
    icon: LucideIcons.lockKeyhole,
    steps: const [
      'En Perfil, toca **Cambiar clave**.',
      'Escribe tu clave actual.',
      'Escribe tu clave nueva y repítela.',
      'Toca **Guardar clave nueva**.',
      'Listo: tu clave nueva sirve en la app y en la web.',
    ],
  ),
  HelpVideo(
    id: 'contacto',
    title: 'Cambiar tu correo o teléfono',
    duration: _s(26.5),
    topic: HelpVideoTopic.account,
    keywords: 'correo teléfono email celular editar perfil',
    icon: LucideIcons.mail,
    steps: const [
      'En Perfil, toca el lápiz junto a tu nombre.',
      'Toca **Correo** o **Teléfono**.',
      'Escribe el correo y toca **Enviar código**.',
      'Escribe el código de 6 dígitos.',
      'Listo: tu correo nuevo quedó verificado.',
    ],
  ),
  HelpVideo(
    id: 'rif',
    title: 'Descargar mi RIF',
    duration: _s(20.7),
    topic: HelpVideoTopic.rif,
    featured: true,
    keywords: 'comprobante pdf descargar registro de información fiscal',
    icon: LucideIcons.fileText,
    steps: const [
      'En Inicio, toca **Mi RIF**.',
      'Toca **Descargar**.',
      'Listo: es el mismo comprobante del portal web.',
    ],
  ),
  HelpVideo(
    id: 'rif-actualizar',
    title: 'Actualizar los datos del RIF',
    duration: _s(28.5),
    topic: HelpVideoTopic.rif,
    keywords: 'actualizar rif dirección modificar datos',
    icon: LucideIcons.filePen,
    steps: const [
      'En Inicio, toca **Mi RIF** y luego **Actualizar RIF**.',
      'Revisa tus datos actuales y toca **Continuar**.',
      'Cambia los datos de tu dirección fiscal.',
      'Revisa y toca **Enviar solicitud**.',
      'Listo: tus datos quedan actualizados en el padrón del SENIAT.',
    ],
  ),
  HelpVideo(
    id: 'domicilio',
    title: 'Cambiar tu domicilio fiscal',
    duration: _s(33.2),
    topic: HelpVideoTopic.rif,
    keywords: 'dirección domicilio fiscal mudanza',
    icon: LucideIcons.mapPinHouse,
    steps: const [
      'En Perfil, toca **Domicilios**.',
      'Toca **Actualizar domicilio fiscal** y luego **Continuar**.',
      'Cambia el dato nuevo, por ejemplo el sector.',
      'Toca **Continuar** y luego **Enviar solicitud**.',
      'Listo: tu domicilio fiscal queda actualizado.',
    ],
  ),
  HelpVideo(
    id: 'cartelera',
    title: 'Tu cartelera fiscal',
    duration: _s(26.5),
    topic: HelpVideoTopic.rif,
    keywords: 'cartelera por pagar pagadas declaradas obligaciones',
    icon: LucideIcons.folderOpen,
    steps: const [
      'En la barra, toca **Cartelera**.',
      'Elige **Por pagar** o **Pagadas**.',
      'Toca una obligación para ver su detalle.',
      'Listo: en una empresa ves también las declaradas.',
    ],
  ),
  HelpVideo(
    id: 'calendario',
    title: 'Tus obligaciones por vencer',
    duration: _s(23.2),
    topic: HelpVideoTopic.rif,
    keywords: 'calendario vencimientos fechas obligaciones compromisos',
    icon: LucideIcons.calendarClock,
    steps: const [
      'En la barra, toca **Calendario**.',
      'Los días con un punto tienen compromisos.',
      'Toca un día para ver sus compromisos.',
      'Listo: abajo ves tus próximos compromisos, con su fecha y su estado.',
    ],
  ),
  HelpVideo(
    id: 'cambiar-perfil',
    title: 'Cambiar a tu empresa',
    duration: _s(20.5),
    topic: HelpVideoTopic.companies,
    featured: true,
    keywords: 'cambiar perfil empresa persona jurídica',
    icon: LucideIcons.arrowLeftRight,
    steps: const [
      'En Inicio, toca tus iniciales, arriba a la derecha.',
      'Busca la empresa y tócala.',
      'Listo: ya estás en el perfil de tu empresa.',
    ],
  ),
  HelpVideo(
    id: 'empresa',
    title: 'Pedir acceso a una empresa',
    duration: _s(30.9),
    topic: HelpVideoTopic.companies,
    keywords: 'vincular empresa rol autorizado representante legal acceso',
    icon: LucideIcons.building2,
    steps: const [
      'En Perfil, toca **Vincular otra empresa**.',
      'Escribe el RIF de la empresa.',
      'Confirma que es la empresa.',
      'Elige tu rol: autorizado o representante legal.',
      'Revisa y toca **Enviar solicitud**.',
      'Listo: la empresa revisa tu solicitud.',
    ],
  ),
  HelpVideo(
    id: 'invitacion',
    title: 'Aceptar una invitación',
    duration: _s(25.9),
    topic: HelpVideoTopic.companies,
    keywords: 'invitación aceptar empresa acceso',
    icon: LucideIcons.mailCheck,
    steps: const [
      'En Perfil, toca **Solicitudes e invitaciones**.',
      'Abre la pestaña **Solicitudes**.',
      'En la invitación, toca **Aceptar**.',
      'Revisa y toca **Confirmar**.',
      'Listo: la empresa ya está en Mis empresas.',
    ],
  ),
  HelpVideo(
    id: 'invitar',
    title: 'Dar acceso a otra persona',
    duration: _s(32.2),
    topic: HelpVideoTopic.companies,
    keywords: 'invitar contador acceso rol usuario autorizado',
    icon: LucideIcons.userRoundPlus,
    steps: const [
      'En Servicios, toca **Personas y accesos**.',
      'Toca **Invitar usuario**.',
      'Escribe la cédula de la persona.',
      'Elige su rol en la empresa.',
      'Toca **Verificar usuario** y luego **Enviar invitación**.',
      'Listo: tendrá acceso cuando acepte la invitación.',
    ],
  ),
  HelpVideo(
    id: 'aprobar',
    title: 'Aprobar una solicitud de acceso',
    duration: _s(27.9),
    topic: HelpVideoTopic.companies,
    keywords: 'aprobar solicitud acceso administrador',
    icon: LucideIcons.userCheck,
    steps: const [
      'En Servicios, toca **Personas y accesos**.',
      'Abre **Solicitudes** y toca la persona.',
      'Revisa los datos y toca **Aprobar**.',
      'Confirma con **Aprobar**.',
      'Listo: la persona ya tiene acceso a la empresa.',
    ],
  ),
];
