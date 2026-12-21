import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/profile/data/taxpayer_user_profile_mapper.dart';

import '../../../support/taxpayer_fixtures.dart';

void main() {
  test('el perfil lleva el cierre fiscal del padron', () {
    final profile = TaxpayerProfileDto.fromJson(
      naturalProfileJson,
    ).toUserProfile();

    expect(profile.fiscalYearEnd, '31/Diciembre');
  });

  test('sin cierre en el padron, queda ausente', () {
    final profile = const TaxpayerProfileDto().toUserProfile();

    expect(profile.fiscalYearEnd, isNull);
  });
}
