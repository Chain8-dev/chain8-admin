// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Chain8:Admin
// SPDX-License-Identifier: Apache-2.0

// Chain8:Admin widget test - theme and SDUI host smoke test.
//
// Chain8AdminApp bootstraps via fetchRuntimeContext (a network call on the web
// origin), so pumping the whole app in a test would hang on the spinner or hit
// the network. The app's fallback theme is sentin8Theme() (main.dart when no
// runtime context is present), so assert that layer plus the route parsing the
// SDUI host depends on: a `/{service}/{page}` hash route must resolve to one
// service and one admin page, and a query string must survive as extra props.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentin8/sentin8.dart' show sentin8Theme;

/// Resolve a hash route into `(service, page, extraProps)` the same way the
/// shell does, so the route contract is pinned without the network.
({String service, String page, Map<String, dynamic>? props})? parseRoute(
  String route,
) {
  if (route == '/settings' || route == '/') return null;
  final trimmed = route.replaceFirst('/', '');
  final slash = trimmed.indexOf('/');
  if (slash <= 0) return null;
  final service = trimmed.substring(0, slash);
  var page = trimmed.substring(slash + 1);
  Map<String, dynamic>? props;
  if (page.contains('?')) {
    final uri = Uri.parse(page);
    page = uri.path;
    for (final entry in uri.queryParameters.entries) {
      props ??= <String, dynamic>{};
      props[entry.key] = entry.value;
    }
  }
  return (service: service, page: page, props: props);
}

void main() {
  testWidgets('sentin8Theme produces a light Material 3 scheme',
      (tester) async {
    final theme = sentin8Theme();
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, isNot(Colors.transparent));

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(body: Text('Chain8:Admin')),
      ),
    );
    expect(find.text('Chain8:Admin'), findsOneWidget);
  });

  test('hash route resolves to a service and admin page', () {
    final resolved = parseRoute('/chain8-node/operations');
    expect(resolved?.service, 'chain8-node');
    expect(resolved?.page, 'operations');
    expect(resolved?.props, isNull);

    final nested = parseRoute('/chain8-issuer/claims');
    expect(nested?.service, 'chain8-issuer');
    expect(nested?.page, 'claims');
  });

  test('hash route with a query string carries extra props', () {
    final resolved = parseRoute('/chain8-node/operations/new?type=transfer');
    expect(resolved?.service, 'chain8-node');
    expect(resolved?.page, 'operations/new');
    expect(resolved?.props?['type'], 'transfer');
  });

  test('unknown or app-local routes resolve to no service page', () {
    expect(parseRoute('/settings'), isNull);
    expect(parseRoute('/'), isNull);
    expect(parseRoute('/chain8-node'), isNull);
  });
}
