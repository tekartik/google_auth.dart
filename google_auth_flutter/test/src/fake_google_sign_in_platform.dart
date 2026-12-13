import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

/// Fake id token.
const fakeIdToken = 'fake-id-token';

/// Fake access token.
const fakeAccessToken = 'fake-access-token';

/// Fake server auth code.
const fakeServerAuthCode = 'fake-server-auth-code';

/// A user signed in silently, authorizing any scope without interaction.
class FakeGoogleSignInPlatform extends GoogleSignInPlatform {
  /// The parameters of [init], null until called.
  InitParameters? initParameters;

  /// The scopes of each client authorization request.
  final authorizedScopes = <List<String>>[];

  @override
  Future<void> init(InitParameters params) async {
    initParameters = params;
  }

  @override
  Future<AuthenticationResults?>? attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) async => const AuthenticationResults(
    user: GoogleSignInUserData(email: 'user@example.com', id: 'user-id'),
    authenticationTokens: AuthenticationTokenData(idToken: fakeIdToken),
  );

  @override
  bool supportsAuthenticate() => true;

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async => (await attemptLightweightAuthentication(
    const AttemptLightweightAuthenticationParameters(),
  ))!;

  @override
  bool authorizationRequiresUserInteraction() => false;

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async {
    authorizedScopes.add(params.request.scopes);
    return const ClientAuthorizationTokenData(accessToken: fakeAccessToken);
  }

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async =>
      const ServerAuthorizationTokenData(serverAuthCode: fakeServerAuthCode);

  @override
  Future<void> signOut(SignOutParams params) async {}

  @override
  Future<void> disconnect(DisconnectParams params) async {}
}
