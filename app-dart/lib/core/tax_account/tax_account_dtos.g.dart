// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tax_account_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PaymentCommitmentDto _$PaymentCommitmentDtoFromJson(
  Map<String, dynamic> json,
) => _PaymentCommitmentDto(
  impuesto: json['impuesto'] as String?,
  renta: json['renta'] as String?,
  periodo: json['periodo'] as String?,
  tipoDocumento: json['tipoDocumento'] as String?,
  nroDocumento: json['nroDocumento'] as String?,
  concepto: json['concepto'] as String?,
  fechaVencimiento: json['fechaVencimiento'] as String?,
  fechaOperacion: json['fechaOperacion'] as String?,
  origen: json['origen'] as String?,
  monto: json['monto'] as num?,
  situacion: json['situacion'] as String?,
  idDocumentoOrigen: (json['idDocumentoOrigen'] as num?)?.toInt(),
  noExpediente: json['noExpediente'] as String?,
  idCompromiso: (json['idCompromiso'] as num?)?.toInt(),
);

Map<String, dynamic> _$PaymentCommitmentDtoToJson(
  _PaymentCommitmentDto instance,
) => <String, dynamic>{
  'impuesto': instance.impuesto,
  'renta': instance.renta,
  'periodo': instance.periodo,
  'tipoDocumento': instance.tipoDocumento,
  'nroDocumento': instance.nroDocumento,
  'concepto': instance.concepto,
  'fechaVencimiento': instance.fechaVencimiento,
  'fechaOperacion': instance.fechaOperacion,
  'origen': instance.origen,
  'monto': instance.monto,
  'situacion': instance.situacion,
  'idDocumentoOrigen': instance.idDocumentoOrigen,
  'noExpediente': instance.noExpediente,
  'idCompromiso': instance.idCompromiso,
};

_AccountTransactionDto _$AccountTransactionDtoFromJson(
  Map<String, dynamic> json,
) => _AccountTransactionDto(
  impuesto: json['impuesto'] as String?,
  renta: json['renta'] as String?,
  periodo: json['periodo'] as String?,
  tipoDocumento: json['tipoDocumento'] as String?,
  codTipoDocumento: json['codTipoDocumento'] as String?,
  nroDocumento: json['nroDocumento'] as String?,
  concepto: json['concepto'] as String?,
  codConcepto: json['codConcepto'] as String?,
  descripcionTransaccion: json['descripcionTransaccion'] as String?,
  fechaVencimiento: json['fechaVencimiento'] as String?,
  fechaOperacion: json['fechaOperacion'] as String?,
  origen: json['origen'] as String?,
  monto: json['monto'] as num?,
  situacion: json['situacion'] as String?,
  codSituacion: json['codSituacion'] as String?,
  idDocumentoOrigen: (json['idDocumentoOrigen'] as num?)?.toInt(),
  idOrigen: (json['idOrigen'] as num?)?.toInt(),
  naturaleza: json['naturaleza'] as String?,
  noExpediente: json['noExpediente'] as String?,
  mostrarNumeroCertificado: json['mostrarNumeroCertificado'] as bool?,
);

Map<String, dynamic> _$AccountTransactionDtoToJson(
  _AccountTransactionDto instance,
) => <String, dynamic>{
  'impuesto': instance.impuesto,
  'renta': instance.renta,
  'periodo': instance.periodo,
  'tipoDocumento': instance.tipoDocumento,
  'codTipoDocumento': instance.codTipoDocumento,
  'nroDocumento': instance.nroDocumento,
  'concepto': instance.concepto,
  'codConcepto': instance.codConcepto,
  'descripcionTransaccion': instance.descripcionTransaccion,
  'fechaVencimiento': instance.fechaVencimiento,
  'fechaOperacion': instance.fechaOperacion,
  'origen': instance.origen,
  'monto': instance.monto,
  'situacion': instance.situacion,
  'codSituacion': instance.codSituacion,
  'idDocumentoOrigen': instance.idDocumentoOrigen,
  'idOrigen': instance.idOrigen,
  'naturaleza': instance.naturaleza,
  'noExpediente': instance.noExpediente,
  'mostrarNumeroCertificado': instance.mostrarNumeroCertificado,
};

_UnreconciledPaymentDto _$UnreconciledPaymentDtoFromJson(
  Map<String, dynamic> json,
) => _UnreconciledPaymentDto(
  impuesto: json['impuesto'] as String?,
  renta: json['renta'] as String?,
  nroDocumento: json['nroDocumento'] as String?,
  periodo: json['periodo'] as String?,
  fechaRecaudacion: json['fechaRecaudacion'] as String?,
  fechaOperacion: json['fechaOperacion'] as String?,
  monto: json['monto'] as num?,
  descripcion: json['descripcion'] as String?,
  codigoBanco: (json['codigoBanco'] as num?)?.toInt(),
  nombreBanco: json['nombreBanco'] as String?,
);

Map<String, dynamic> _$UnreconciledPaymentDtoToJson(
  _UnreconciledPaymentDto instance,
) => <String, dynamic>{
  'impuesto': instance.impuesto,
  'renta': instance.renta,
  'nroDocumento': instance.nroDocumento,
  'periodo': instance.periodo,
  'fechaRecaudacion': instance.fechaRecaudacion,
  'fechaOperacion': instance.fechaOperacion,
  'monto': instance.monto,
  'descripcion': instance.descripcion,
  'codigoBanco': instance.codigoBanco,
  'nombreBanco': instance.nombreBanco,
};
