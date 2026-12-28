// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Chain8:Admin
// SPDX-License-Identifier: Apache-2.0

// Chain8:Admin app context - central runtime state.
//
// Holds the AppRuntimeContext, the BFF auth provider and the per-service
// clients, and provides them to the widget tree through an InheritedWidget.

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'auth_provider.dart';
import 'bootstrap.dart';
import 'services.dart';

/// Central app context tying runtime context, auth and services together.
class Chain8Context extends ChangeNotifier {
  /// Singleton instance for the one console window.
  static Chain8Context? instance;

  final AppRuntimeContext runtimeContext;
  final AuthProvider auth;
  final String correlationId;

  Chain8Context._({
    required this.runtimeContext,
    required this.auth,
    required this.correlationId,
  }) {
    Chain8Context.instance = this;
    auth.addListener(_onAuthChanged);
    _updateServices();
  }

  /// Create the app context after bootstrap.
  static Future<Chain8Context> create(AppRuntimeContext runtimeContext) async {
    final correlationId = generateCorrelationId(prefix: 'chain8-admin');
    final auth = AuthProvider(
      bffBaseUrl: runtimeContext.bffBaseUrl,
      authDomain: runtimeContext.authDomain,
      logPrefix: 'Chain8:Admin',
    );
    auth.onRedirect = (String url) {
      web.window.location.href = url;
    };
    await auth.init();
    return Chain8Context._(
      runtimeContext: runtimeContext,
      auth: auth,
      correlationId: correlationId,
    );
  }

  Chain8Services? _services;

  /// Typed per-service clients, rebuilt when the session changes.
  Chain8Services? get services => _services;

  void _onAuthChanged() {
    _updateServices();
    notifyListeners();
  }

  void _updateServices() {
    _services = Chain8Services(
      bffBaseUrl: runtimeContext.bffBaseUrl,
      csrfToken: auth.csrfToken,
      correlationId: correlationId,
    );
  }

  @override
  void dispose() {
    auth.removeListener(_onAuthChanged);
    auth.dispose();
    Chain8Context.instance = null;
    super.dispose();
  }
}

/// Provides the [Chain8Context] to the widget tree.
class Chain8ContextProvider extends StatefulWidget {
  /// The resolved runtime context.
  final AppRuntimeContext runtimeContext;

  /// The subtree that reads the context.
  final Widget child;

  /// Build the provider around [child].
  const Chain8ContextProvider({
    super.key,
    required this.runtimeContext,
    required this.child,
  });

  /// Read the context from the nearest provider, or null outside one.
  static Chain8Context? of(BuildContext context) {
    final inherited =
        context.dependOnInheritedWidgetOfExactType<Chain8ContextInherited>();
    return inherited?.context;
  }

  @override
  State<Chain8ContextProvider> createState() => _Chain8ContextProviderState();
}

class _Chain8ContextProviderState extends State<Chain8ContextProvider> {
  Chain8Context? _context;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final created = await Chain8Context.create(widget.runtimeContext);
    if (mounted) {
      setState(() {
        _context = created;
      });
    }
  }

  @override
  void dispose() {
    _context?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_context == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Chain8ContextInherited(
      context: _context!,
      child: widget.child,
    );
  }
}

/// The inherited holder for [Chain8Context].
///
/// Extends [InheritedNotifier] so a descendant that reads the context through
/// `dependOnInheritedWidgetOfExactType` rebuilds whenever the auth session
/// changes - the shell follows sign-in and sign-out without any polling.
class Chain8ContextInherited extends InheritedNotifier<Chain8Context> {
  /// Wrap [child] with the app [context].
  const Chain8ContextInherited({
    super.key,
    required Chain8Context context,
    required super.child,
  }) : super(notifier: context);

  /// The app context value.
  Chain8Context get context => notifier!;
}
