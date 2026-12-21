import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/onboarding/data/fake_new_person_repository.dart';
import 'package:seniat/features/onboarding/data/fake_onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/data/new_person_api.dart';
import 'package:seniat/features/onboarding/data/new_person_repository_impl.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_api.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';

part 'onboarding_session_providers.g.dart';

/// Cliente de `/api/onboarding/**`.
@Riverpod(keepAlive: true)
OnboardingSessionApi onboardingSessionApi(Ref ref) =>
    OnboardingSessionApi(ref.watch(dioProvider));

/// Sesion de onboarding, real o de demo segun el flavor.
///
/// Una sola instancia: el fake guarda las sesiones en memoria.
@Riverpod(keepAlive: true)
OnboardingSessionRepository onboardingSessionRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? FakeOnboardingSessionRepository()
    : ApiOnboardingSessionRepository(ref.watch(onboardingSessionApiProvider));

/// Cliente de `/api/onboarding/process/new-person` y la certificacion.
@Riverpod(keepAlive: true)
NewPersonApi newPersonApi(Ref ref) => NewPersonApi(ref.watch(dioProvider));

/// "Soy nuevo", real o de demo segun el flavor.
@Riverpod(keepAlive: true)
NewPersonRepository newPersonRepository(Ref ref) => AppConfig.useFakeAuth
    ? FakeNewPersonRepository()
    : ApiNewPersonRepository(ref.watch(newPersonApiProvider));
