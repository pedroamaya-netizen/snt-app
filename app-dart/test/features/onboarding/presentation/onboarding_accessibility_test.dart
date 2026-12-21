import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/router/company_processes.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/presentation/screens/account_situation_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/activate_account_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_account_check_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_activated_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_credentials_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_form_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_link_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_panel_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_rif_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/create_credentials_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/identity_card_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/information_review_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/liveness_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/new_account_intro_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_login_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_success_screen.dart';

import '../../../support/demo_otp_check.dart';
import '../../../support/fake_address_catalogs.dart';
import '../../../support/fake_company_catalogs.dart';
import '../../../support/load_app_fonts.dart';
import '../../../support/tiny_png.dart';

/// Desafio siempre listo: "Verificar identidad" monta el captcha.
class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: kTinyPng);
}

/// Las condiciones adversas que CLAUDE.md exige que toda pantalla sobreviva.
///
/// 320px es el ancho logico de un iPhone SE de primera generacion y de varios
/// Android economicos que siguen en uso; 1.6 es un ajuste de tipografia
/// habitual entre personas con baja vision. Juntos son el peor caso realista.
const _narrow = Size(320, 640);
const _textScale = 1.6;

/// Cada pantalla del flujo, con datos suficientes para dibujarse.
Map<String, Widget> _screens() {
  const address = FiscalAddress(
    state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
    parish: CatalogOption(code: '10', label: 'EL VALLE'),
    city: CatalogOption(code: '001', label: 'CARACAS'),
    postalZone: CatalogOption(code: '1010', label: '1010'),
    sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
    sectorName: 'Los Jardines',
    roadType: CatalogOption(code: '01', label: 'CALLE'),
    roadName: '9 Corta',
    buildingType: CatalogOption(code: '04', label: 'CASA'),
    buildingName: 'Nro 278',
    premisesType: CatalogOption.premisesNotApplicable,
  );

  return {
    'ActivateAccountScreen': ActivateAccountScreen(
      requiresCaptcha: false,
      onContinue: (_, _, _) async => null,
      onSignIn: () {},
    ),
    'AccountSituationScreen': AccountSituationScreen(
      onSelectSituation: (_) {},
    ),
    'OnboardingLoginScreen': OnboardingLoginScreen(
      onSubmit: (_) async {},
      captchaBuilder: _captchaStandIn,
      demoHint: 'Demo: usuario, clave y cualquier código.',
    ),
    'InformationReviewScreen': InformationReviewScreen(
      process: const ProcessStep(
        name: 'Registro de persona natural',
        step: 6,
        total: 6,
      ),
      data: const OnboardingData(
        situation: AccountSituation.newUser,
        identity: OnboardingDemoSource.identity,
        email: VerifiedContact(
          value: 'correo@test.dev',
          isVerified: true,
        ),
        phone: VerifiedContact(value: '0412-000-0001', isVerified: true),
        address: address,
        addressConfirmed: true,
      ),
      onContinue: () {},
      onEditAddress: () {},
      onEditEmail: () {},
      onEditPhone: () {},
    ),
    'IdentityCardScreen': IdentityCardScreen(
      process: const ProcessStep(
        name: 'Actualización de datos',
        step: 1,
        total: 7,
      ),
      identity: OnboardingDemoSource.identity,
      onSubmit: (_) async => null,
      onReportDiscrepancy: () {},
    ),
    'NewAccountIntroScreen': NewAccountIntroScreen(
      process: const ProcessStep(
        name: 'Registro de persona natural',
        step: 1,
        total: 6,
      ),
      onStart: () {},
    ),
    'CreateCredentialsScreen': CreateCredentialsScreen(
      process: const ProcessStep(
        name: 'Registro de persona natural',
        step: 6,
        total: 6,
      ),
      onCheckUsername: (_) async => null,
      onSubmit: (_, _) async => null,
      onCreated: () {},
    ),
    'LivenessConsentScreen': LivenessConsentScreen(
      process: const ProcessStep(
        name: 'Actualización de datos',
        step: 1,
        total: 7,
      ),
      onStart: () {},
    ),
    'ContactInputScreen (correo)': ContactInputScreen(
      process: const ProcessStep(
        name: 'Actualización de datos',
        step: 2,
        total: 7,
      ),
      channel: ContactChannel.email,
      onSubmit: (_) async => null,
    ),
    'ContactInputScreen (teléfono)': ContactInputScreen(
      process: const ProcessStep(
        name: 'Actualización de datos',
        step: 2,
        total: 7,
      ),
      channel: ContactChannel.phone,
      onSubmit: (_) async => null,
    ),
    // El cambio de telefono de Perfil: la nota de 48 h encima del boton.
    'ContactInputScreen (con nota)': ContactInputScreen(
      process: const ProcessStep(name: 'Editar perfil', step: 1, total: 1),
      channel: ContactChannel.phone,
      mobileOnly: true,
      note:
          'Después de este cambio no podrás volver a cambiar tu teléfono ni '
          'tu domicilio durante 48 horas.',
      onSubmit: (_) async => null,
    ),
    'OtpVerificationScreen': OtpVerificationScreen(
      channel: ContactChannel.email,
      destination: OnboardingDemoSource.suggestedEmail,
      onSubmitCode: demoOtpCheck(() async => null),
    ),
    'AddressFormScreen': AddressFormScreen(
      address: address,
      catalogs: FakeAddressCatalogs(),
      onReview: (_) {},
    ),
    // --- Persona juridica ---
    'CompanyPanelScreen': CompanyPanelScreen(
      process: companyAccessProcess.at(2),
      rif: 'J-00000001-1',
      onDocument: (_, _) {},
    ),
    'CompanyRifScreen': CompanyRifScreen(
      process: companyActivationProcess,
      onFound: (_) {},
    ),
    'CompanyCredentialsScreen': CompanyCredentialsScreen(
      process: companyAccessProcess,
      onSubmit: (_, _) async => null,
    ),
    'CompanyCredentialsScreen (solo clave)': CompanyCredentialsScreen(
      process: companyAccessProcess,
      fixedUsername: 'jpendiente000000022',
      onSubmit: (_, _) async => null,
    ),
    'CompanyPanelScreen (camino B, sin la empresa)': CompanyPanelScreen(
      process: companyActivationProcess,
      showsStepLabel: false,
      rif: CompanyDemoSource.sarenCompany.rif,
      onDocument: (_, _) {},
    ),
    'CompanyDataScreen': CompanyDataScreen(
      process: companyActivationProcess.at(2),
      application: NewCompanyApplication(
        rif: 'J500733780',
        legalName: 'SOLUCIONES TECH MEG 2627',
        registryNumber: '11',
        registryVolume: '2',
        incorporationDate: DateTime(2021, 1, 15),
      ),
      catalogs: FakeCompanyCatalogs(),
      onNext: (_) {},
    ),
    'CompanyActivityScreen': CompanyActivityScreen(
      process: companyActivationProcess.at(4),
      application: const NewCompanyApplication(rif: 'J500733780'),
      catalogs: FakeCompanyCatalogs(),
      onNext: (_) {},
    ),
    'CompanySummaryScreen': CompanySummaryScreen(
      process: companyActivationProcess.at(5),
      activatedBy: 'MARITZABEL DEL VALLE REQUENA RODRIGUEZ',
      application: const NewCompanyApplication(
        rif: 'J500733780',
        legalName: 'SOLUCIONES TECH MEG 2627',
        address: address,
      ),
      errorMessage:
          'Ha ocurrido un problema al intentar registrar la empresa en '
          'SENIAT.',
      onEditData: () {},
      onEditAddress: () {},
      onEditActivity: () {},
      onSubmit: () {},
    ),
    'CompanyInscriptionScreen (carga)': CompanyInscriptionScreen(
      run: () => Completer<InscriptionOutcome>().future,
      onOutcome: (_) {},
    ),
    'CompanyAlreadyRegisteredScreen': CompanyAlreadyRegisteredScreen(
      rif: 'J-50073378-0',
      onGoHome: () {},
    ),
    'CompanyActivationScreen (carga)': CompanyActivationScreen(
      run: () => Completer<ActivationOutcome>().future,
      onOutcome: (_) {},
    ),
    'CompanyActivatedScreen': CompanyActivatedScreen(
      process: companyAccessProcess.completed,
      activatedAt: DateTime(2026, 7, 28, 10, 45),
      legalName: 'INVERSIONES ORINOCO DIGITAL, C.A.',
      rif: 'J-50073378-0',
      activatedBy: 'MARITZABEL DEL VALLE REQUENA RODRIGUEZ',
      onContinue: () {},
    ),
    'CompanyAccountCheckScreen': CompanyAccountCheckScreen(
      process: companyAccessProcess.at(3),
      check: CompanyAccountCheck.signIn,
      rif: 'J-00000001-1',
      onContinue: () {},
    ),
    'OnboardingSuccessScreen (cuenta nueva)': OnboardingSuccessScreen(
      process: const ProcessStep(
        name: 'Registro de persona natural',
        step: 8,
        total: 7,
      ),
      data: const OnboardingData(
        situation: AccountSituation.newUser,
        identity: OnboardingDemoSource.identity,
        address: address,
        createdUsername: 'mariana.salas2026',
      ),
      onGoHome: () {},
    ),
    'OnboardingSuccessScreen': OnboardingSuccessScreen(
      process: const ProcessStep(
        name: 'Actualización de datos',
        step: 8,
        total: 7,
      ),
      data: const OnboardingData(
        situation: AccountSituation.existingUser,
        identity: OnboardingDemoSource.identity,
        address: address,
        biometricsEnabled: true,
      ),
      onGoHome: () {},
    ),
  };
}

/// Captcha de reemplazo: la pantalla recibe el bloque real desde el router, y
/// lo que se mide aca es que su propio layout aguante tipografia grande.
Widget _captchaStandIn({
  required TextEditingController controller,
  required FocusNode focusNode,
  required bool enabled,
  required ValueChanged<String> onChanged,
  required ValueChanged<String> onSubmitted,
  String? errorText,
}) => AppTextField(
  label: 'Código de verificación',
  controller: controller,
  focusNode: focusNode,
  enabled: enabled,
  errorText: errorText,
  onChanged: onChanged,
  onSubmitted: onSubmitted,
);

void main() {
  // Con la fuente de reemplazo el texto mide distinto y este test estaria
  // midiendo un layout que no es el de la app.
  setUpAll(loadAppFonts);

  group('el flujo sobrevive a 320px con tipografía al 160%', () {
    _screens().forEach((name, screen) {
      testWidgets(name, (tester) async {
        tester.view
          ..physicalSize = _narrow * tester.view.devicePixelRatio
          ..devicePixelRatio = tester.view.devicePixelRatio;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              demoHelpersEnabledProvider.overrideWithValue(true),
              captchaProvider.overrideWith(_ReadyCaptcha.new),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: const MediaQueryData(
                  textScaler: TextScaler.linear(_textScale),
                ),
                child: screen,
              ),
            ),
          ),
        );
        // Una pantalla de carga tiene un spinner indefinido y `pumpAndSettle`
        // no terminaria nunca: se avanza a pasos fijos.
        if (name.endsWith('(carga)')) {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
        } else {
          await tester.pumpAndSettle();
        }

        // takeException devuelve el overflow amarillo y negro: si el contenido
        // no cabe y no hay scroll que lo absorba, aparece aca.
        expect(
          tester.takeException(),
          isNull,
          reason: '$name desborda en 320px con textScale $_textScale',
        );
      });
    });
  });
}
