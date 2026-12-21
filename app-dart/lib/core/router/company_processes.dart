import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';

/// Proceso del camino A en el rediseno v3 (`ACCESO_PJ` de `procesos.tsx`).
const companyAccessProcess = ProcessStep(
  name: 'Acceso empresarial',
  step: 1,
  total: 4,
);

/// Proceso del camino B en el rediseno v3 (`ACTIVA` de `procesos.tsx`): RIF,
/// datos, direccion, actividad y resumen.
const companyActivationProcess = ProcessStep(
  name: 'Activación de empresa',
  step: 1,
  total: 5,
);

/// Solicitud recien enviada: la barra de `ACCESO_PJ` completa, con el nombre
/// propio que le da el prototipo.
const companyRequestPendingProcess = ProcessStep(
  name: 'Autorización pendiente',
  step: 5,
  total: 4,
);

/// Punto del proceso de [situation]: [accessStep] en el camino A y
/// [activationStep] en el B.
ProcessStep companyProcessFor(
  CompanySituation situation,
  int accessStep,
  int activationStep,
) => switch (situation) {
  CompanySituation.existingUser => companyAccessProcess.at(accessStep),
  CompanySituation.newRif => companyActivationProcess.at(activationStep),
};
