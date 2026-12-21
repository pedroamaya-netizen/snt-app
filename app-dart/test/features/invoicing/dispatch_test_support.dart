import 'package:mocktail/mocktail.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/domain/dispatch_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';

/// Repositorio de despachos simulado.
class MockDispatchRepository extends Mock implements DispatchRepository {}

/// La factura de los vectores del core (`IntencionDespachoTest`).
const dispatchInvoiceId = '3fa85f64-5717-4562-b3fc-2c963f66afa6';

/// Un despacho con la forma de `DespachoResponse` del core-facturador. Los
/// RIF y nombres son de prueba.
Map<String, dynamic> dispatchJson({
  String id = 'd0000000-0000-4000-8000-000000000001',
  String type = 'GUIA_DESPACHO',
  String status = 'PENDIENTE_FACTURAR',
  String number = '000001',
  Map<String, dynamic>? invoice,
  List<Map<String, dynamic>>? lines,
  Map<String, dynamic> extra = const {},
}) => {
  'id': id,
  'tipo': type,
  'tipoEtiqueta': type == 'GUIA_DESPACHO'
      ? 'Guía de despacho'
      : 'Orden de entrega',
  'numero': number,
  'numeroControl': '00-00000002',
  'leyendaControl': 'Nº de control 00-00000002',
  'rangoControl': {
    'desde': '00-00000001',
    'hasta': '00-00001000',
    'generadoEn': '2026-12-01T08:00:00-04:00',
  },
  'estado': status,
  'fechaEmision': '2026-12-11T09:30:00-04:00',
  'fechaTraslado': '2026-12-11',
  'emisor': {
    'rif': 'J000000011',
    'nombre': 'EMISOR DE PRUEBA, C.A.',
    'domicilio': 'Av. Principal, Caracas',
  },
  'destinatario': {'rif': 'J412345678', 'nombre': 'MANUFACTURAS ARAGUA C.A.'},
  'direccionDestino': 'Zona Industrial San Vicente, galpón 3, Maracay',
  'motivo': 'CONSIGNACION',
  'motivoEtiqueta': 'Consignación',
  'motivoDescripcion': null,
  'transporte': {
    'placa': 'AB123CD',
    'vehiculo': 'Camión NPR blanco',
    'conductorCedula': 'V12345678',
    'conductorNombre': 'PEDRO PÉREZ',
  },
  'lineas':
      lines ??
      [
        {
          'linea': 1,
          'lineaFactura': null,
          'cantidad': 10,
          'unidad': 'UND',
          'descripcion': 'Silla plástica | blanca',
        },
        {
          'linea': 2,
          'lineaFactura': null,
          'cantidad': 2.50,
          'unidad': 'KG',
          'descripcion': 'Tornillos',
        },
      ],
  'factura': invoice,
  'facturadaEn': null,
  'entregadaEn': null,
  'firma': {
    'certificado': '0A1B2C',
    'firmante': 'EMISOR DE PRUEBA',
    'metodo': 'DISPOSITIVO',
    'fecha': '2026-12-11T09:30:00-04:00',
  },
  'huella': 'abc123',
  'leyendas': [
    'Providencia SNAT/2026/00093.',
    'SENIAT.',
    'Rango de control 00-00000001 al 00-00001000.',
  ],
  ...extra,
};

/// [dispatchJson] como entidad.
Dispatch sampleDispatch({
  String id = 'd0000000-0000-4000-8000-000000000001',
  String type = 'GUIA_DESPACHO',
  String status = 'PENDIENTE_FACTURAR',
  String number = '000001',
  Map<String, dynamic>? invoice,
  List<Map<String, dynamic>>? lines,
  Map<String, dynamic> extra = const {},
}) => DispatchDto.dispatch(
  dispatchJson(
    id: id,
    type: type,
    status: status,
    number: number,
    invoice: invoice,
    lines: lines,
    extra: extra,
  ),
);

/// Una guia de venta del flujo unico (15/12), con precios y pesos, como la
/// manda el core de la rama `feature/fe_despacho-flujo-unico`.
Map<String, dynamic> saleDispatchJson({
  String id = 's0000000-0000-4000-8000-000000000001',
  String type = 'GUIA_DESPACHO',
  String billing = 'PENDIENTE',
  String validity = 'EMITIDA',
  String? deliveredAt,
  Map<String, dynamic>? invoice,
  Map<String, dynamic> extra = const {},
}) => dispatchJson(
  id: id,
  type: type,
  status: deliveredAt != null
      ? 'ENTREGADA'
      : billing == 'PENDIENTE'
      ? 'PENDIENTE_FACTURAR'
      : 'FACTURADA',
  invoice: invoice,
  lines: [
    {
      'linea': 1,
      'lineaFactura': null,
      'cantidad': 10,
      'unidad': 'UND',
      'descripcion': 'Silla plástica | blanca',
      'precioUnitario': 25.50,
      'subtotal': 255.00,
      'pesoUnitarioKg': 1.200,
      'pesoKg': 12.000,
    },
    {
      'linea': 2,
      'lineaFactura': null,
      'cantidad': 2.50,
      'unidad': 'CAJA',
      'descripcion': 'Tornillos',
      'precioUnitario': 100,
      'subtotal': 250.00,
      'pesoTotalKg': 12.000,
      'pesoKg': 12.000,
    },
  ],
  extra: {
    'motivo': 'VENTA',
    'motivoEtiqueta': 'Venta',
    'vigencia': validity,
    'facturacion': billing,
    'entregadaEn': deliveredAt,
    'conPrecios': true,
    'totalReferencial': 505.00,
    'pesoTotalKg': 24.000,
    ...extra,
  },
);

/// [saleDispatchJson] como entidad.
Dispatch saleDispatch({
  String id = 's0000000-0000-4000-8000-000000000001',
  String type = 'GUIA_DESPACHO',
  String billing = 'PENDIENTE',
  String validity = 'EMITIDA',
  String? deliveredAt,
  Map<String, dynamic>? invoice,
  Map<String, dynamic> extra = const {},
}) => DispatchDto.dispatch(
  saleDispatchJson(
    id: id,
    type: type,
    billing: billing,
    validity: validity,
    deliveredAt: deliveredAt,
    invoice: invoice,
    extra: extra,
  ),
);

/// Una orden de entrega de la factura de los vectores.
Dispatch sampleOrder({String id = 'o0000000-0000-4000-8000-000000000001'}) =>
    DispatchDto.dispatch(
      dispatchJson(
        id: id,
        type: 'ORDEN_ENTREGA',
        status: 'ENTREGADA',
        invoice: {
          'id': dispatchInvoiceId,
          'numero': '000007',
          'numeroControl': '00-00000001',
          'fechaEmision': '2026-12-10T10:00:00-04:00',
        },
        lines: [
          {
            'linea': 1,
            'lineaFactura': 1,
            'cantidad': 4,
            'unidad': 'UND',
            'descripcion': 'Silla',
          },
        ],
      ),
    );

/// La seccion de despachos de una factura con la forma de
/// `EntregasFacturaResponse`.
Map<String, dynamic> deliveriesJson({
  String status = 'PARCIAL',
  List<Map<String, dynamic>>? lines,
  List<Map<String, dynamic>> orders = const [],
}) => {
  'facturaId': dispatchInvoiceId,
  'numero': '000007',
  'numeroControl': '00-00000001',
  'estado': status,
  'lineas':
      lines ??
      [
        {
          'linea': 1,
          'descripcion': 'Silla',
          'facturado': 10,
          'entregado': 4,
          'pendiente': 6,
        },
        {
          'linea': 2,
          'descripcion': 'Mesa',
          'facturado': 2,
          'entregado': 2,
          'pendiente': 0,
        },
      ],
  'ordenes': orders,
};

/// [deliveriesJson] como entidad.
InvoiceDeliveries sampleDeliveries({
  String status = 'PARCIAL',
  List<Map<String, dynamic>>? lines,
  List<Map<String, dynamic>> orders = const [],
}) => DispatchDto.deliveries(
  deliveriesJson(status: status, lines: lines, orders: orders),
);
