import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';

/// Datos de demostracion de la Cartelera.
///
/// **Es el unico archivo de la feature con datos inventados.** Cuando exista el
/// backend se reemplaza por un datasource remoto y ninguna pantalla se entera.
///
/// Los valores del **espacio empresa** estan alineados a proposito con
/// `HomeDemoSource`, que cuenta la misma historia desde el Inicio: 8 de 10
/// soportes al dia, la licencia municipal vence el 10/08/2026, el IVA requiere
/// actualizacion y hay tres obligaciones pendientes. Si estos numeros se
/// despegaran de aquellos, el usuario veria dos cuentas distintas de lo mismo
/// en dos pantallas contiguas. Su fecha de referencia es el **28/07/2026**.
///
/// El **espacio personal es la excepcion**: sus obligaciones son los cinco
/// items del comp de maquetado, con fechas de 2025, y por eso el Inicio y la
/// Cartelera personal no cuentan lo mismo. Ver [personalObligations].
///
/// Nada de lo que hay aca es un dato real.
abstract final class PortfolioDemoSource {
  // ---------------------------------------------------------------------------
  // Espacio personal — Mariana Salas, sin actividad economica.
  // ---------------------------------------------------------------------------

  /// Obligaciones de la persona natural.
  ///
  /// **Son los cinco items del comp de maquetado**, uno por combinacion de
  /// prioridad y forma de la tarjeta: dos altas (una con monto y otra sin),
  /// dos medias (idem) y una baja. Sirven para ver la lista completa —los tres
  /// colores de borde, con y sin beneficio, con y sin monto— sin tener que
  /// cambiar de perfil.
  ///
  /// ⚠️ **Se apartan de la regla de la v10 a proposito.** Un RIF personal sin
  /// actividad economica no declara IVA, no presenta retenciones y no tiene
  /// actas de asamblea: eso es de la empresa vinculada, y la v10 prohibe
  /// mezclarlo. Estan aca porque el comp los pide para maquetar la vista. Antes
  /// de conectar el backend, esta lista vuelve a lo que de verdad le
  /// corresponde a una persona natural.
  ///
  /// La fecha de referencia de estos cinco es **21/07/2025**, la del comp, y no
  /// el 28/07/2026 del resto de la demo.
  static const personalObligations = <TaxObligation>[
    TaxObligation(
      id: 'iva-junio-2025',
      kind: ObligationKind.filing,
      title: 'IVA — Período junio 2025',
      description:
          'Declaración de IVA del período junio 2025. Vence mañana: '
          'presentarla hoy evita el recargo por presentación extemporánea.',
      deadline: '22/07/2025',
      dueDate: CalendarDay(2025, 7, 22),
      daysLeft: 1,
      priority: ObligationPriority.high,
      status: ObligationStatus.pending,
      amount: 'Bs. 45.320,00',
      benefit: 'Descuento del 5% en próxima declaración',
    ),
    TaxObligation(
      id: 'actualizacion-rif',
      kind: ObligationKind.taxId,
      title: 'Actualización de datos del RIF',
      description:
          'Confirma tu domicilio fiscal en el RIF para conservar la solvencia '
          'tributaria y poder seguir firmando documentos.',
      deadline: '22/07/2025',
      dueDate: CalendarDay(2025, 7, 22),
      daysLeft: 1,
      priority: ObligationPriority.high,
      status: ObligationStatus.pending,
      benefit: 'Mantener solvencia tributaria vigente',
    ),
    TaxObligation(
      id: 'islr-estimada-2025',
      kind: ObligationKind.filing,
      title: 'ISLR — Estimada 2025',
      description:
          'Declaración estimada de Impuesto Sobre la Renta del ejercicio '
          '2025.',
      deadline: '30/09/2025',
      dueDate: CalendarDay(2025, 9, 30),
      daysLeft: 71,
      priority: ObligationPriority.medium,
      status: ObligationStatus.pending,
      amount: 'Bs. 12.800,00',
      benefit: 'Sin recargo si paga antes del 15/09',
    ),
    TaxObligation(
      id: 'acta-asamblea',
      kind: ObligationKind.document,
      title: 'Acta de Asamblea Comercial MG',
      description:
          'Cargue el acta de asamblea registrada para mantener el expediente '
          'al día.',
      deadline: '15/08/2025',
      dueDate: CalendarDay(2025, 8, 15),
      daysLeft: 25,
      priority: ObligationPriority.medium,
      status: ObligationStatus.pending,
    ),
    TaxObligation(
      id: 'retencion-iva-julio-2025',
      kind: ObligationKind.withholding,
      title: 'Retención IVA — Julio 2025',
      description:
          'Presente los comprobantes de retención de IVA del período julio '
          '2025.',
      deadline: '15/08/2025',
      dueDate: CalendarDay(2025, 8, 15),
      daysLeft: 25,
      priority: ObligationPriority.low,
      status: ObligationStatus.pending,
      amount: 'Bs. 8.100,00',
    ),
  ];

  /// Cartelera Fiscal de la persona natural.
  ///
  /// Tres requerimientos aplicables y tres soportes, que es lo que el Inicio
  /// informa como "3 de 3 documentos". El que vence pronto es la cedula, y es
  /// el mismo "1 documento personal por actualizar" del panel.
  static const personalPortfolio = TaxPortfolio(
    ownerName: 'Mariana Salas',
    ownerTaxId: 'V123456789',
    requirements: [
      PortfolioRequirement(
        id: 'p1-rif',
        group: 1,
        title: 'Certificado de RIF actualizado',
        subtitle: 'Registro de Información Fiscal personal vigente',
        status: RequirementStatus.valid,
        available: true,
        current: true,
        details: [
          RequirementDetail('RIF', 'V123456789'),
          RequirementDetail('Estado', 'Activo'),
          RequirementDetail('Emisión', '12/03/2024'),
          RequirementDetail('Próxima renovación', '12/03/2027'),
        ],
        documents: [
          RequirementDocument(
            name: 'Certificado de RIF personal',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '12/03/2024',
          ),
        ],
      ),
      PortfolioRequirement(
        id: 'p2-islr',
        group: 2,
        title: 'Última declaración definitiva de ISLR',
        subtitle: 'Ejercicio fiscal 2024, presentada y pagada',
        status: RequirementStatus.valid,
        available: true,
        current: true,
        details: [
          RequirementDetail('Ejercicio', '2024'),
          RequirementDetail('Presentación', '28/03/2025'),
          RequirementDetail('Estado del pago', 'Pagado'),
        ],
        documents: [
          RequirementDocument(
            name: 'Declaración de ISLR 2024',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '28/03/2025',
          ),
          RequirementDocument(
            name: 'Comprobante de pago de ISLR 2024',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '28/03/2025',
          ),
        ],
      ),
      PortfolioRequirement(
        id: 'p3-identidad',
        group: 3,
        title: 'Documento de identidad vigente',
        subtitle: 'Cédula o pasaporte validado con el SAIME',
        status: RequirementStatus.expiringSoon,
        available: true,
        current: false,
        alert: 'La validación de tu cédula vence el 30/08/2026',
        details: [
          RequirementDetail('Documento', 'Cédula de identidad'),
          RequirementDetail('Validado con', 'SAIME'),
          RequirementDetail('Vence', '30/08/2026'),
        ],
        documents: [
          RequirementDocument(
            name: 'Cédula validada con el SAIME',
            type: 'PDF',
            status: RequirementStatus.expiringSoon,
            date: '30/08/2023',
          ),
          RequirementDocument(
            name: 'Renovación de la validación SAIME',
            type: 'PDF',
            status: RequirementStatus.pending,
            date: 'Sin presentar',
          ),
        ],
      ),
      PortfolioRequirement(
        id: 'p4-spe',
        group: 4,
        title: 'Providencia de Sujeto Pasivo Especial',
        subtitle: 'Si aplica — designación y retenciones',
        status: RequirementStatus.notApplicable,
        available: false,
        current: false,
        notApplicableReason: 'No estás designada como Sujeto Pasivo Especial',
      ),
      PortfolioRequirement(
        id: 'p5-facturacion',
        group: 5,
        title: 'Autorización de facturación',
        subtitle: 'Si aplica — emisión de facturas como persona natural',
        status: RequirementStatus.notApplicable,
        available: false,
        current: false,
        notApplicableReason:
            'Tu RIF personal no tiene actividad económica '
            'registrada',
      ),
    ],
  );

  // ---------------------------------------------------------------------------
  // Espacio empresa — Inversiones Orinoco Digital, C.A.
  // ---------------------------------------------------------------------------

  /// Obligaciones de la empresa.
  ///
  /// Son tres, que es el `obligationsPending: 3` del panel empresarial.
  static const companyObligations = <TaxObligation>[
    TaxObligation(
      id: 'iva-julio-2026',
      kind: ObligationKind.filing,
      title: 'IVA — Período julio 2026',
      description:
          'Declaración de IVA del período julio 2026. El borrador ya está '
          'preparado por la contadora y espera la firma del representante '
          'legal.',
      deadline: '05/08/2026',
      dueDate: CalendarDay(2026, 8, 5),
      daysLeft: 8,
      priority: ObligationPriority.high,
      status: ObligationStatus.pending,
      amount: 'Bs. 53.420,00',
      benefit: 'Descuento del 5% en la próxima declaración',
    ),
    TaxObligation(
      id: 'licencia-municipal',
      kind: ObligationKind.document,
      title: 'Licencia de Actividades Económicas',
      description:
          'La licencia municipal de la sede principal vence el 10/08/2026. '
          'Renuévela ante la alcaldía y cargue el certificado actualizado en '
          'la Cartelera Fiscal.',
      deadline: '10/08/2026',
      dueDate: CalendarDay(2026, 8, 10),
      daysLeft: 13,
      priority: ObligationPriority.medium,
      status: ObligationStatus.pending,
    ),
    TaxObligation(
      id: 'retencion-iva-julio',
      kind: ObligationKind.withholding,
      title: 'Retención de IVA — Julio 2026',
      description:
          'Presente los comprobantes de retención de IVA del período julio '
          '2026.',
      deadline: '15/08/2026',
      dueDate: CalendarDay(2026, 8, 15),
      daysLeft: 18,
      priority: ObligationPriority.medium,
      status: ObligationStatus.pending,
      amount: 'Bs. 8.100,00',
    ),
  ];

  /// Cartelera Fiscal de la empresa.
  ///
  /// Diez soportes, ocho al dia: los dos que faltan son la declaración y el
  /// comprobante de IVA de julio. Es exactamente el "8 de 10 documentos al día"
  /// del panel empresarial.
  static const companyPortfolio = TaxPortfolio(
    ownerName: 'Inversiones Orinoco Digital, C.A.',
    ownerTaxId: 'J000000022',
    requirements: [
      PortfolioRequirement(
        id: 'c1-rif',
        group: 1,
        title: 'Certificado de RIF actualizado',
        subtitle: 'RIF jurídico y constancia de domicilio fiscal',
        status: RequirementStatus.valid,
        available: true,
        current: true,
        details: [
          RequirementDetail('RIF', 'J000000022'),
          RequirementDetail('Actividad', 'Servicios digitales'),
          RequirementDetail('Domicilio', 'Av. Libertador, Torre Plaza, Piso 8'),
          RequirementDetail('Próxima renovación', '10/03/2027'),
        ],
        documents: [
          RequirementDocument(
            name: 'Certificado de RIF jurídico',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '10/03/2024',
          ),
          RequirementDocument(
            name: 'Constancia de domicilio fiscal',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '10/03/2024',
          ),
        ],
      ),
      PortfolioRequirement(
        id: 'c2-iva',
        group: 2,
        title: 'Última declaración de IVA y su comprobante',
        subtitle: 'Período mensual más reciente',
        status: RequirementStatus.pending,
        available: false,
        current: false,
        alert: 'Falta la declaración de julio 2026, que vence el 05/08',
        details: [
          RequirementDetail('Último período presentado', 'Junio 2026'),
          RequirementDetail('Presentación', '05/07/2026'),
          RequirementDetail('Estado del pago', 'Pagado'),
          RequirementDetail('Período en curso', 'Julio 2026'),
        ],
        documents: [
          RequirementDocument(
            name: 'Declaración de IVA — Junio 2026',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '05/07/2026',
          ),
          RequirementDocument(
            name: 'Comprobante de pago de IVA — Junio 2026',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '05/07/2026',
          ),
          RequirementDocument(
            name: 'Declaración de IVA — Julio 2026',
            type: 'PDF',
            status: RequirementStatus.pending,
            date: 'Sin presentar',
          ),
          RequirementDocument(
            name: 'Comprobante de pago de IVA — Julio 2026',
            type: 'PDF',
            status: RequirementStatus.pending,
            date: 'Sin presentar',
          ),
        ],
      ),
      PortfolioRequirement(
        id: 'c3-islr',
        group: 3,
        title: 'Última declaración definitiva de ISLR',
        subtitle: 'Ejercicio 2025 y pagos estimados 2026',
        status: RequirementStatus.valid,
        available: true,
        current: true,
        details: [
          RequirementDetail('Ejercicio', '2025'),
          RequirementDetail('Presentación', '28/03/2026'),
          RequirementDetail('Estado del pago', 'Pagado'),
          RequirementDetail('Pagos estimados', '1er trimestre 2026'),
        ],
        documents: [
          RequirementDocument(
            name: 'Declaración de ISLR 2025',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '28/03/2026',
          ),
          RequirementDocument(
            name: 'Comprobante de pago de ISLR 2025',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '28/03/2026',
          ),
          RequirementDocument(
            name: 'Pago estimado del 1er trimestre 2026',
            type: 'PDF',
            status: RequirementStatus.valid,
            date: '15/04/2026',
          ),
        ],
      ),
      PortfolioRequirement(
        id: 'c4-licencia',
        group: 4,
        title: 'Licencia de Actividades Económicas',
        subtitle: 'Patente municipal de la sede principal',
        status: RequirementStatus.expiringSoon,
        available: true,
        current: false,
        alert: 'La licencia vence el 10/08/2026 — renuévela antes de esa fecha',
        details: [
          RequirementDetail('Municipio', 'Libertador'),
          RequirementDetail('Actividad', 'Servicios digitales'),
          RequirementDetail('N° de documento', 'LAE-2023-007834'),
          RequirementDetail('Vencimiento', '10/08/2026'),
        ],
        documents: [
          RequirementDocument(
            name: 'Licencia de Actividades Económicas',
            type: 'PDF',
            status: RequirementStatus.expiringSoon,
            date: '10/08/2023',
          ),
        ],
      ),
      PortfolioRequirement(
        id: 'c5-spe',
        group: 5,
        title: 'Providencia de Sujeto Pasivo Especial',
        subtitle: 'Si aplica — designación y retenciones',
        status: RequirementStatus.notApplicable,
        available: false,
        current: false,
        notApplicableReason:
            'La empresa no está designada como Sujeto Pasivo Especial',
      ),
      PortfolioRequirement(
        id: 'c6-exoneraciones',
        group: 6,
        title: 'Soportes de exenciones o exoneraciones',
        subtitle: 'Si aplica — normas y certificaciones vigentes',
        status: RequirementStatus.notApplicable,
        available: false,
        current: false,
        notApplicableReason: 'Sin exenciones ni exoneraciones activas',
      ),
    ],
  );
}
