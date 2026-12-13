import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:tekartik_google_auth/google_auth_impl.dart';

import 'auth_client.dart';
import 'platform/platform.dart' as platform;

/// If you use the google_identity_services_web package directly for a custom
/// "Sign In With Google" button.
///
/// Web only, throws on any other platform.
Future<void> tekartikGoogleAuthInitializeGsi({required String clientId}) =>
    platform.webInitializeGsi(clientId: clientId);

/// The single initialization of [GoogleSignIn.instance], shared by every
/// auth: google_sign_in 7 is initialized once per app.
Future<void>? _googleSignInInitialized;

/// The client id [_googleSignInInitialized] was started with.
String? _googleSignInClientId;

Future<void> _initializeGoogleSignIn(String clientId) {
  var initialized = _googleSignInInitialized;
  if (initialized != null) {
    if (clientId != _googleSignInClientId) {
      tekartikGoogleAuthLog(
        'google sign in already initialized with another client id, '
        '$clientId ignored',
      );
    }
    return initialized;
  }
  _googleSignInClientId = clientId;
  var id = clientId.isEmpty ? null : clientId;
  // Android ignores the client id, it needs the web client id as the server
  // client id (google_sign_in 6 did this itself), unless it is found in
  // google-services.json.
  var isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  return _googleSignInInitialized = GoogleSignIn.instance.initialize(
    clientId: isAndroid ? null : id,
    serverClientId: isAndroid ? id : null,
  );
}

/// Flutter implementation of [TekartikGoogleAuth], using google_sign_in.
class TekartikGoogleAuthFlutter with TekartikGoogleAuthMixin {
  @override
  final TekartikGoogleAuthService service;

  @override
  final TekartikGoogleAuthOptions options;

  final _client = GoogleAuthClientService();
  late final StreamSubscription<GoogleSignInAuthenticationEvent> _subscription;

  /// The signed in account, null if none.
  GoogleSignInAccount? _account;

  /// Flutter implementation of [TekartikGoogleAuth], using google_sign_in.
  TekartikGoogleAuthFlutter({required this.service, required this.options}) {
    // Sign ins made elsewhere (the web button, the lightweight sign in on the
    // web) only come through the events.
    _subscription = googleSignIn.authenticationEvents.listen(
      (event) {
        switch (event) {
          case GoogleSignInAuthenticationEventSignIn():
            _setAccount(event.user);
          case GoogleSignInAuthenticationEventSignOut():
            _setAccount(null);
        }
      },
      onError: (Object error) {
        tekartikGoogleAuthLog('authentication error: $error');
      },
    );
  }

  /// Underlying google sign in ([GoogleSignIn.instance]), for advanced usage.
  ///
  /// Await [googleSignInReady] before calling it.
  GoogleSignIn get googleSignIn => GoogleSignIn.instance;

  /// Resolves once [googleSignIn] is initialized (initializing it with the
  /// client id of [options] if no auth did yet).
  Future<void> get googleSignInReady => _initializeGoogleSignIn(clientId);

  /// The scopes asked for the authorization, the basic profile ones if none
  /// were given (as google_sign_in 6 did).
  List<String> get _authorizationScopes => scopes.isEmpty
      ? const [tekartikGoogleAuthEmailScope, tekartikGoogleAuthProfileScope]
      : scopes;

  void _setAccount(GoogleSignInAccount? account) {
    if (account?.id != _account?.id) {
      // Signed out or another account (web sign in button): the cached
      // client belongs to the previous one.
      _client.clear();
    }
    _account = account;
    currentUserAdd(_toUser(account));
  }

  TekartikGoogleAuthUser? _toUser(GoogleSignInAccount? account) {
    if (account == null) {
      return null;
    }
    return TekartikGoogleAuthUser(
      id: account.id,
      email: account.email,
      displayName: account.displayName,
      photoUrl: account.photoUrl,
    );
  }

  @override
  Future<TekartikGoogleAuthUser?> signIn() async {
    try {
      await googleSignInReady;
      if (!googleSignIn.supportsAuthenticate()) {
        // Web: only the rendered button signs in.
        tekartikGoogleAuthLog('signIn not supported, render the button');
        return null;
      }
      var account = await googleSignIn.authenticate(
        scopeHint: _authorizationScopes,
      );
      _setAccount(account);
      return _toUser(account);
    } catch (error) {
      tekartikGoogleAuthLog('error signing in: $error');
      return null;
    }
  }

  @override
  Future<TekartikGoogleAuthUser?> signInSilently() async {
    var account = _account;
    if (account != null) {
      return _toUser(account);
    }
    try {
      await googleSignInReady;
      var future = googleSignIn.attemptLightweightAuthentication();
      if (future == null) {
        // Web: a sign in, if any, comes later through the events.
        return _toUser(_account);
      }
      account = await future;
      if (account != null) {
        _setAccount(account);
      }
      return _toUser(account);
    } catch (error) {
      tekartikGoogleAuthLog('error signing in silently: $error');
      return null;
    }
  }

  @override
  Future<void> signOut() async {
    _client.clear();
    await googleSignInReady;
    await googleSignIn.signOut();
    _setAccount(null);
  }

  /// Authenticated client, signing in (silently first, then interactively
  /// except on the web) and asking for the scopes if needed.
  @override
  Future<AuthClient?> getClient() async {
    if (_account == null) {
      await signInSilently();
    }
    if (_account == null) {
      // No longer sign in on the web (the button does).
      await signIn();
    }
    var account = _account;
    if (account == null) {
      tekartikGoogleAuthLog('no current user');
      return null; // User cancelled or failed to sign in
    }
    try {
      return await _client.getClient(account, _authorizationScopes);
    } on GoogleSignInException catch (error) {
      tekartikGoogleAuthLog('error authorizing: $error');
      return null;
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    _client.clear();
    await super.close();
  }

  /// Renders a web sign-in button.
  ///
  /// Throws an error if not on web platform.
  Widget webSignInButton() {
    // The button waits for the initialization.
    unawaited(
      googleSignInReady.catchError((Object error) {
        tekartikGoogleAuthLog('error initializing: $error');
      }),
    );
    return platform.webRenderButton();
  }
}

/// Flutter google auth service, using google_sign_in.
///
/// Use the [tekartikGoogleAuthServiceFlutter] global object.
class TekartikGoogleAuthServiceFlutter with TekartikGoogleAuthServiceMixin {
  @override
  String get name => 'flutter';

  @override
  TekartikGoogleAuth auth(TekartikGoogleAuthOptions options) {
    return getInstance(
      options,
      () => TekartikGoogleAuthFlutter(service: this, options: options),
    );
  }
}

TekartikGoogleAuthServiceFlutter? _tekartikGoogleAuthServiceFlutter;

/// The flutter (google_sign_in) google auth service.
TekartikGoogleAuthServiceFlutter get tekartikGoogleAuthServiceFlutter =>
    _tekartikGoogleAuthServiceFlutter ??= TekartikGoogleAuthServiceFlutter();
