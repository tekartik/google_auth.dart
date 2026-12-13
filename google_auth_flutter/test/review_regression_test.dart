import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:tekartik_google_auth_flutter/google_auth_flutter.dart';

import 'src/fake_google_sign_in_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the debug log prints no token', () async {
    GoogleSignInPlatform.instance = FakeGoogleSignInPlatform();
    var logs = <String>[];
    debugTekartikGoogleAuthService = true;
    try {
      await runZoned(
        () async {
          var auth = tekartikGoogleAuthServiceFlutter.auth(
            TekartikGoogleAuthOptions(clientId: 'review_regression'),
          ) as TekartikGoogleAuthFlutter;
          await auth.signInSilently();
          var client = await auth.getClient();
          expect(client, isNotNull);
          await auth.close();
        },
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) => logs.add(line),
        ),
      );
    } finally {
      debugTekartikGoogleAuthService = false;
    }
    expect(logs, isNotEmpty);
    for (var line in logs) {
      expect(line, isNot(contains(fakeIdToken)));
      expect(line, isNot(contains(fakeAccessToken)));
      expect(line, isNot(contains(fakeServerAuthCode)));
    }
  });
}
