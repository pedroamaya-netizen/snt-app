import 'package:seniat/features/support/domain/entities/assistant_message.dart';

/// Datos de demostracion de atencion al contribuyente.
///
/// **Es el unico archivo de la feature con datos inventados.**
///
/// Nada de lo que hay aca es un dato real.
abstract final class SupportDemoSource {
  /// Sugerencias del asistente en el espacio personal.
  static const personalPresets = <AssistantPreset>[
    AssistantPreset(
      question: '¿Qué tengo pendiente?',
      answer:
          'Tienes 2 obligaciones personales abiertas:\n\n'
          '• ISLR — Ejercicio 2025, con plazo al 30/09/2026\n'
          '• Documento de identidad por actualizar, al 30/08/2026\n\n'
          'Te conviene empezar por la cédula, que vence antes.',
      action: AssistantAction.portfolio,
    ),
    AssistantPreset(
      question: '¿Cuándo debo declarar?',
      answer:
          'Tu próxima declaración es el ISLR del ejercicio 2025, con fecha '
          'límite el 30 de septiembre de 2026. Si la presentas antes del 15 de '
          'septiembre no tiene recargo.',
      action: AssistantAction.portfolio,
    ),
    AssistantPreset(
      question: '¿Qué documento está por vencerse?',
      answer:
          'La validación de tu cédula con el SAIME vence el 30/08/2026. El '
          'resto de tus documentos está al día.',
    ),
    AssistantPreset(
      question: '¿Mi RIF está vigente?',
      answer:
          'Sí. El RIF no vence. Puedes '
          'mostrar el código QR de Mi RIF para que un tercero lo verifique.',
      action: AssistantAction.taxId,
    ),
  ];

  /// Sugerencias del asistente en el espacio de empresa.
  ///
  /// Son distintas a las personales a proposito: la v10 exige que el asistente
  /// responda sobre el perfil activo, y preguntar "¿que tengo pendiente?" como
  /// empresa y recibir las obligaciones personales seria justo la confusion que
  /// la separacion de espacios busca evitar.
  static const companyPresets = <AssistantPreset>[
    AssistantPreset(
      question: '¿Qué tiene pendiente la empresa?',
      answer:
          'Inversiones Orinoco Digital tiene 3 obligaciones abiertas:\n\n'
          '• IVA — Período julio 2026, vence el 05/08\n'
          '• Licencia de Actividades Económicas, vence el 10/08\n'
          '• Retención de IVA — Julio 2026, vence el 15/08\n\n'
          'La declaración de IVA ya tiene borrador y espera firma.',
      action: AssistantAction.portfolio,
    ),
    AssistantPreset(
      question: '¿Cómo está la cartelera fiscal?',
      answer:
          'La empresa tiene 8 de 10 soportes al día. Faltan la declaración y '
          'el comprobante de IVA de julio, y la licencia municipal vence '
          'pronto.',
      action: AssistantAction.portfolio,
    ),
    AssistantPreset(
      question: '¿Quién firmó la última declaración?',
      answer:
          'La declaración de IVA de junio 2026 la preparó Ana Pérez '
          '(contadora) y la firmó Carlos Rivas (representante legal) el '
          '05/07/2026.',
    ),
    AssistantPreset(
      question: '¿El RIF de la empresa está vigente?',
      answer: 'Sí. El RIF J000000022 no vence.',
      action: AssistantAction.taxId,
    ),
  ];

  /// Respuesta cuando la pregunta no coincide con ninguna sugerencia.
  ///
  /// Dice explicitamente que no reemplaza a un especialista. Un asistente que
  /// improvisa una respuesta tributaria es peor que uno que admite el limite.
  static const fallbackAnswer =
      'No tengo una respuesta preparada para eso.\n\n'
      'Puedo orientarte sobre tus obligaciones, tus documentos y tu RIF. Para '
      'decisiones que tengan consecuencias fiscales, consulta con un '
      'especialista del SENIAT.';
}
