import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:tekartik_google_auth_flutter/google_auth_flutter.dart';

import 'src/fake_google_sign_in_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // google_sign_in is initialized once, by the first auth using it.
  var platform = FakeGoogleSignInPlatform();
  GoogleSignInPlatform.instance = platform;

  group('tekartikGoogleAuthServiceFlutter', () {
    test('global service', () {
      expect(
        tekartikGoogleAuthServiceFlutter,
        same(tekartikGoogleAuthServiceFlutter),
      );
      expect(tekartikGoogleAuthServiceFlutter.name, 'flutter');
    });

    test('auth() reuses the instance for equal options', () {
      var options = TekartikGoogleAuthOptions(clientId: '');
      var auth = tekartikGoogleAuthServiceFlutter.auth(options);
      expect(
        tekartikGoogleAuthServiceFlutter.auth(
          TekartikGoogleAuthOptions(clientId: ''),
        ),
        same(auth),
      );
      expect(auth.service, tekartikGoogleAuthServiceFlutter);
    });
  });

  group('TekartikGoogleAuthFlutter', () {
    test('is a TekartikGoogleAuth', () {
      var auth = tekartikGoogleAuthServiceFlutter.auth(
        TekartikGoogleAuthOptions(clientId: 'flutter_test_client'),
      ) as TekartikGoogleAuthFlutter;
      expect(auth, isA<TekartikGoogleAuth>());
      expect(auth.isSignedIn, isFalse);
      expect(auth.currentUser, isNull);
    });

    test('scopes are forwarded to google sign in', () async {
      var auth = tekartikGoogleAuthServiceFlutter.auth(
        TekartikGoogleAuthOptions(
          clientId: 'flutter_test_scopes',
          scopes: [
            tekartikGoogleAuthEmailScope,
            tekartikGoogleAuthUserInfoProfileScope,
          ],
        ),
      ) as TekartikGoogleAuthFlutter;
      expect(auth.scopes, [
        'email',
        'https://www.googleapis.com/auth/userinfo.profile',
      ]);
      platform.authorizedScopes.clear();
      expect(await auth.getClient(), isNotNull);
      expect(platform.authorizedScopes, [
        ['email', 'https://www.googleapis.com/auth/userinfo.profile'],
      ]);
      // Initialized once, with the client id of the first auth using it,
      // given as the server client id on Android (the platform of the
      // tests).
      expect(platform.initParameters?.serverClientId, 'flutter_test_scopes');
      expect(platform.initParameters?.clientId, isNull);
      await auth.signOut();
      expect(auth.currentUser, isNull);
      await auth.close();
    });

    test('the basic profile scopes are asked when none are given', () async {
      var auth = tekartikGoogleAuthServiceFlutter.auth(
        TekartikGoogleAuthOptions(clientId: 'flutter_test_no_scopes'),
      ) as TekartikGoogleAuthFlutter;
      platform.authorizedScopes.clear();
      expect(await auth.getClient(), isNotNull);
      expect(platform.authorizedScopes, [
        ['email', 'profile'],
      ]);
      expect(auth.currentUser?.id, 'user-id');
      await auth.signOut();
      await auth.close();
    });
  });
}
