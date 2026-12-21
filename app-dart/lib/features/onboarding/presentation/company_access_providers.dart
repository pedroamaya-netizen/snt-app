import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/features/onboarding/data/api_company_access_repository.dart';
import 'package:seniat/features/onboarding/data/demo_company_access_repository.dart';
import 'package:seniat/features/onboarding/domain/company_access_repository.dart';

part 'company_access_providers.g.dart';

/// Vinculo y solicitudes de acceso a una empresa. Simulado con
/// `USE_FAKE_AUTH`; en cualquier otro caso lee el backend.
@Riverpod(keepAlive: true)
CompanyAccessRepository companyAccessRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? const DemoCompanyAccessRepository()
    : ApiCompanyAccessRepository(ref.watch(relationshipsSourceProvider));
