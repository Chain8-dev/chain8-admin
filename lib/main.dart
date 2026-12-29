// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Chain8:Admin
// SPDX-License-Identifier: Apache-2.0

// Chain8:Admin main entry point.
//
// Bootstrap flow:
// 1. Call GET /v1/app/runtime/context on the app's own origin; TLS injects the
//    instance headers.
// 2. Receive AppRuntimeContext (auth domain, BFF domain, org, env, branding).
// 3. Build the app context (auth session + per-service BFF clients).
// 4. Render the operator shell, or an explicit bootstrap error (fail closed).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:web/web.dart' as web;

import 'app_context.dart';
import 'bootstrap.dart';
import 'pages/chain8_shell.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Semantics for e2e ARIA access.
  SemanticsBinding.instance.ensureSemantics();
  runApp(const Chain8AdminApp());
}

/// Root widget - bootstraps the runtime context and renders the shell.
class Chain8AdminApp extends StatefulWidget {
  /// Create the app.
  const Chain8AdminApp({super.key});

  @override
  State<Chain8AdminApp> createState() => _Chain8AdminAppState();
}

class _Chain8AdminAppState extends State<Chain8AdminApp> {
  AppRuntimeContext? _runtimeContext;
  String? _bootstrapError;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      // The app's own origin, so the TLS proxy injects the instance hostname.
      final appBaseUrl = web.window.location.origin;
      final context = await fetchRuntimeContext(
        appBaseUrl: appBaseUrl,
        logPrefix: 'Chain8:Admin',
      );
      if (!mounted) return;
      setState(() {
        _runtimeContext = context;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _bootstrapError = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final runtime = _runtimeContext;
    final isDark = runtime?.themeMode == 'dark';
    return MaterialApp(
      title: runtime?.displayName.isNotEmpty == true
          ? runtime!.displayName
          : 'Chain8:Admin',
      theme: isDark
          ? sentin8DarkThemeForContext(runtime!)
          : (runtime != null
              ? sentin8ThemeForContext(runtime)
              : sentin8Theme()),
      debugShowCheckedModeBanner: false,
      // Every hash route is rendered by the shell itself: it reads
      // `location.hash` and listens to `hashchange`, so a browser route
      // change (deep link, back/forward, an address-bar edit) must not
      // push a second page. Without a handler Flutter 3.50's Router
      // asks onGenerateRoute/onUnknownRoute for the pushed name, gets
      // null, and throws "Null check operator used on a null value".
      // The settings must ride the route: a route with no name makes
      // Flutter report "/" back to the engine, which resets the address
      // bar and drops the hash the user navigated to.
      onGenerateRoute: (settings) =>
          MaterialPageRoute<void>(settings: settings, builder: (_) => _home()),
      home: _home(),
    );
  }

  Widget _home() {
    if (_bootstrapError != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Bootstrap error',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(_bootstrapError!, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      );
    }
    if (_runtimeContext == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Chain8ContextProvider(
      runtimeContext: _runtimeContext!,
      child: const Chain8Shell(),
    );
  }
}
