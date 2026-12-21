import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/invoicing/data/dtos/dispatch_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

import '../dispatch_test_support.dart';

DispatchRequest _request(DispatchTransport transport) => DispatchRequest(
  type: DispatchType.dispatchGuide,
  destination: 'Maracay',
  transport: transport,
  lines: const [],
);

void main() {
  vehicleTypeTests();
  group('transporte ampliado (18/12)', () {
    test('lee marca, modelo, nº de transporte, licencia y contacto', () {
      final d = sampleDispatch(
        extra: const {
          'transporte': {
            'placa': 'AB123CD',
            'vehiculo': 'Camión NPR blanco',
            'marca': 'Chevrolet',
            'modelo': 'NPR',
            'numeroTransporte': 'TR-0045',
            'conductorCedula': 'V12345678',
            'conductorNombre': 'PEDRO PÉREZ',
            'licencia': '5.ª',
            'contacto': '0414-1234567',
          },
        },
      );

      expect(d.transport.vehicleBrand, 'Chevrolet');
      expect(d.transport.vehicleModel, 'NPR');
      expect(d.transport.transportNumber, 'TR-0045');
      expect(d.transport.driverLicense, '5.ª');
      expect(d.transport.driverContact, '0414-1234567');
    });

    test('un despacho de antes no trae los datos nuevos', () {
      final d = sampleDispatch();

      expect(d.transport.vehicleBrand, isNull);
      expect(d.transport.driverLicense, isNull);
      expect(d.transport.driverContact, isNull);
    });

    test('el cuerpo los manda solo si se escribieron', () {
      const key = ConversionAuthorization.key('1234');
      final full = DispatchDto.requestBody(
        _request(
          const DispatchTransport(
            plate: 'AB123CD',
            vehicleBrand: 'Chevrolet',
            vehicleModel: 'NPR',
            transportNumber: 'TR-0045',
            driverId: 'V12345678',
            driverName: 'Pedro Pérez',
            driverLicense: '5.ª',
            driverContact: '0414-1234567',
          ),
        ),
        key,
      );
      expect(full['transporte'], {
        'placa': 'AB123CD',
        'marca': 'Chevrolet',
        'modelo': 'NPR',
        'numeroTransporte': 'TR-0045',
        'conductorCedula': 'V12345678',
        'conductorNombre': 'Pedro Pérez',
        'licencia': '5.ª',
        'contacto': '0414-1234567',
      });

      final bare = DispatchDto.requestBody(
        _request(
          const DispatchTransport(
            plate: 'AB123CD',
            driverId: 'V12345678',
            driverName: 'Pedro Pérez',
          ),
        ),
        key,
      );
      expect(bare['transporte'], {
        'placa': 'AB123CD',
        'conductorCedula': 'V12345678',
        'conductorNombre': 'Pedro Pérez',
      });
    });
  });
}

void vehicleTypeTests() {
  group('tipo de vehículo y licencia (21/12)', () {
    test('cada tipo exige su grado de licencia', () {
      expect(
        {for (final t in VehicleType.values) t.code: t.license},
        {
          'MOTO': '2DA',
          'AUTOMOVIL': '3RA',
          'CAMIONETA': '3RA',
          'VAN': '3RA',
          'CAMION_LIGERO': '4TA',
          'CAMION': '5TA',
          'GANDOLA': '5TA',
        },
      );
    });

    test('lee el tipo de vehículo; uno que la app no conoce queda vacío', () {
      final known = sampleDispatch(
        extra: const {
          'transporte': {
            'placa': 'AB123CD',
            'tipoVehiculo': 'CAMION_LIGERO',
            'conductorCedula': 'V12345678',
            'conductorNombre': 'PEDRO PÉREZ',
            'licencia': '4TA',
          },
        },
      );
      expect(known.transport.vehicleType, VehicleType.lightTruck);
      expect(known.transport.driverLicense, '4TA');

      final unknown = sampleDispatch(
        extra: const {
          'transporte': {
            'placa': 'AB123CD',
            'tipoVehiculo': 'DRON',
            'conductorCedula': 'V12345678',
            'conductorNombre': 'PEDRO PÉREZ',
          },
        },
      );
      expect(unknown.transport.vehicleType, isNull);
    });

    test('el cuerpo manda el tipo y la licencia que le toca', () {
      const key = ConversionAuthorization.key('1234');
      final body = DispatchDto.requestBody(
        _request(
          const DispatchTransport(
            plate: 'AB123CD',
            vehicleType: VehicleType.motorcycle,
            driverId: 'V12345678',
            driverName: 'Pedro Pérez',
          ),
        ),
        key,
      );
      expect(body['transporte'], {
        'placa': 'AB123CD',
        'tipoVehiculo': 'MOTO',
        'conductorCedula': 'V12345678',
        'conductorNombre': 'Pedro Pérez',
        'licencia': '2DA',
      });
    });
  });
}
