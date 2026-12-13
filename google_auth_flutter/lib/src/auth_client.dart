import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:tekartik_google_auth/google_auth_impl.dart';

/// Authenticated client cache, one client for one account at a time.
class GoogleAuthClientService {
  /// Cached authenticated client.
  ///
  /// The extension builds it with the access token of the moment, no refresh
  /// token and a fake far expiry: it is only reused while that token is still
  /// valid ([_clientMaxAge], the access tokens last an hour) and for the same
  /// account, then built again from a fresh token.
  AuthClient? _authenticatedClient;

  /// When [_authenticatedClient] was built.
  DateTime? _authenticatedClientTime;

  /// The account [_authenticatedClient] was built for.
  String? _authenticatedClientAccountId;

  /// Below the one hour lifetime of the access tokens.
  static const _clientMaxAge = Duration(minutes: 45);

  /// The authenticated client of [account] for [scopes], asking the user to
  /// authorize them if they are not yet.
  ///
  /// Throws a [GoogleSignInException] when the authorization fails or is
  /// refused.
  Future<AuthClient> getClient(
    GoogleSignInAccount account,
    List<String> scopes,
  ) async {
    tekartikGoogleAuthLog('getClient called $_authenticatedClient');
    // Reuse the client while its token is valid, for the same account.
    var authenticatedClient = _authenticatedClient;
    var authenticatedClientTime = _authenticatedClientTime;
    if (authenticatedClient != null &&
        authenticatedClientTime != null &&
        DateTime.now().difference(authenticatedClientTime) < _clientMaxAge &&
        account.id == _authenticatedClientAccountId) {
      return authenticatedClient;
    }
    clear();

    var authorizationClient = account.authorizationClient;
    // Without user interaction first, then asking for the missing scopes.
    var authorization =
        await authorizationClient.authorizationForScopes(scopes) ??
        await authorizationClient.authorizeScopes(scopes);

    // The account id only, never the tokens.
    tekartikGoogleAuthLog('authorized: ${account.id}');
    // Use the extension to create the authenticated client
    authenticatedClient = authorization.authClient(scopes: scopes);
    _authenticatedClient = authenticatedClient;
    _authenticatedClientTime = DateTime.now();
    _authenticatedClientAccountId = account.id;
    tekartikGoogleAuthLog(
      'obtained authenticated client: $authenticatedClient',
    );
    return authenticatedClient;
  }

  /// Forget the cached client.
  void clear() {
    _authenticatedClient = null;
    _authenticatedClientTime = null;
    _authenticatedClientAccountId = null;
  }
}
