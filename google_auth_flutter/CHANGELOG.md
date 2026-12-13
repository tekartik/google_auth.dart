## 0.4.0

* **Breaking**: on `google_sign_in` 7 (was 6) and
  `extension_google_sign_in_as_googleapis_auth` 3, so that it resolves next
  to `firebase_ui_oauth_google` 3. `googleSignIn` is now
  `GoogleSignIn.instance` (no `scopes`, `currentUser`, `requestScopes`), await
  the new `googleSignInReady` before using it. `GoogleSignIn` is initialized
  once per app, with the client id of the first auth that uses it; on
  Android that client id is given as the server client id (the web client
  id, as google_sign_in 6 did).
* `getClient()` asks the scopes through the account authorization client
  (`email` and `profile` when the options have none), and returns null when
  they are refused.

## 0.3.0

* Moved to its own public repository,
  [google_auth.dart](https://github.com/tekartik/google_auth.dart).
* **Breaking**: the package is renamed `tekartik_google_auth_flutter` (was
  `tekartik_google_auth_service_flutter`), and its library
  `google_auth_flutter.dart` (was `google_auth_service_flutter.dart`). The
  class names are unchanged.

## 0.2.0

* **Breaking**: `GoogleAuthServiceFlutter` is renamed `TekartikGoogleAuthFlutter`
  and is now created through `tekartikGoogleAuthServiceFlutter.auth(options)`.
* New `TekartikGoogleAuthServiceFlutter` and its global
  `tekartikGoogleAuthServiceFlutter`.
* `GoogleSignInRenderButton`: the `authService` argument is renamed `auth`, and
  the non web button now actually signs in.

## 0.1.0

* Initial release, extracted from `tekartik_google_auth` 0.1.0.
* `GoogleAuthServiceFlutter` now implements the common `GoogleAuthService`
  interface (`GoogleAuthUser` instead of `GoogleSignInAccount`,
  `getClient()` instead of `client.getClient()`).
* The web only `google_identity_services_web` import is now behind the
  platform conditional import, so the package can be used off web.
