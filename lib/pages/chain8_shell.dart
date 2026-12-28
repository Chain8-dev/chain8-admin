// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Chain8:Admin
// SPDX-License-Identifier: Apache-2.0

// Chain8:Admin shell - sidebar navigation and hash routing.
//
// The console is a rendering host: every service page is defined by the
// owning Chain8 service and painted through the shared Sentin8SduiPage
// (DESIGN.md §2). Hash routes address `#/{service}/{page}`, e.g.
// `#/chain8-node/operations`. The sidebar carries the tenant brand (logo and
// app name) and the signed-in operator menu.

import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../app_context.dart';
import '../auth_provider.dart';
import '../sdui/sdui_page.dart';
import '../theme.dart';
import 'settings_page.dart';

/// The Chain8 operator shell.
class Chain8Shell extends StatefulWidget {
  /// Build the shell.
  const Chain8Shell({super.key});

  @override
  State<Chain8Shell> createState() => _Chain8ShellState();
}

class _Chain8ShellState extends State<Chain8Shell> {
  String _route = '/';
  bool _railCollapsed = false;

  @override
  void initState() {
    super.initState();
    final hash = web.window.location.hash;
    final route = hash.replaceFirst('#', '');
    _route = route.isEmpty ? _Chain8Nav.defaultRoute : route;
    web.window.addEventListener(
      'hashchange',
      ((web.Event event) {
        final next = web.window.location.hash.replaceFirst('#', '');
        if (next.isNotEmpty && next != _route) {
          setState(() {
            _route = next;
          });
        }
      }).toJS,
    );
  }

  void _navigate(String route) {
    final target = route.isEmpty ? _Chain8Nav.defaultRoute : route;
    web.window.history.replaceState(null, '', '#$target');
    setState(() {
      _route = target;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appContext = Chain8ContextProvider.of(context);
    final auth = appContext?.auth;
    final isSignedIn = auth?.state.isSignedIn ?? false;
    final runtime = appContext?.runtimeContext;
    final appName = (runtime?.appName.isNotEmpty ?? false)
        ? runtime!.appName
        : 'Chain8:Admin';
    final displayName = runtime?.displayName ?? appName;
    final logoUrl = runtime?.brandLogoUrl ?? '';

    if (appContext == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!isSignedIn) {
      return _SignInPage(
        auth: auth,
        displayName: displayName,
        logoUrl: logoUrl,
      );
    }

    return Scaffold(
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: _railCollapsed ? 72 : 260,
            child: _Sidebar(
              route: _route,
              onNavigate: _navigate,
              appName: appName,
              logoUrl: logoUrl,
              auth: auth,
              collapsed: _railCollapsed,
              onToggleRail: () => setState(() {
                _railCollapsed = !_railCollapsed;
              }),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _PageContent(route: _route, onNavigate: _navigate)),
        ],
      ),
    );
  }
}

class _SignInPage extends StatelessWidget {
  final BffAuthProvider? auth;
  final String displayName;
  final String logoUrl;

  const _SignInPage({
    this.auth,
    this.displayName = 'Chain8:Admin',
    this.logoUrl = '',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (logoUrl.isNotEmpty)
              networkLogo(
                logoUrl,
                size: 96,
                fallbackWidget: Icon(
                  Icons.account_balance,
                  size: 96,
                  color: Theme.of(context).colorScheme.primary,
                ),
              )
            else
              Icon(
                Icons.account_balance,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
            const SizedBox(height: Sentin8Spacing.lg),
            Text(displayName, style: Sentin8Text.headlineLarge),
            const SizedBox(height: Sentin8Spacing.sm),
            const Text('Staff access only', style: Sentin8Text.bodyMedium),
            const SizedBox(height: Sentin8Spacing.xl),
            FilledButton.icon(
              onPressed: () => auth?.signInWithAuth(),
              icon: const Icon(Icons.login),
              label: const Text('Staff Sign In'),
            ),
            const SizedBox(height: Sentin8Spacing.md),
            const Text(
              'Staff access only - single sign-on',
              style: Sentin8Text.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// One navigation entry: a service section (with pages) or a single page.
class _NavItem {
  final String label;
  final IconData icon;
  final String route;
  final List<_NavItem>? children;

  const _NavItem(this.label, this.icon, this.route, {this.children});
}

/// The published page tree of the Chain8 services.
///
/// The labels and routes mirror what each service publishes through `admin_ui`
/// in its registration; `GET /v1/admin/ui/{page}` serves the definition
/// itself, so the app carries no page definition. The page list is compiled
/// here because the application BFF deliberately blocks the `sys` discovery
/// service; a page appears in the console the moment its registration
/// publishes it.
class _Chain8Nav {
  /// Landing route for the console.
  static const String defaultRoute = '/chain8-node/overview';

  /// The service sections in sidebar order.
  static const List<_NavItem> items = [
    _NavItem(
      'Node',
      Icons.hub,
      '/chain8-node',
      children: [
        _NavItem('Overview', Icons.dashboard, '/chain8-node/overview'),
        _NavItem('Assets', Icons.inventory_2, '/chain8-node/assets'),
        _NavItem(
          'Accounts',
          Icons.account_balance_wallet,
          '/chain8-node/accounts',
        ),
        _NavItem('Blocks', Icons.link, '/chain8-node/blocks'),
        _NavItem('Operations', Icons.receipt_long, '/chain8-node/operations'),
        _NavItem('Validators', Icons.verified_user, '/chain8-node/validators'),
        _NavItem('Votes', Icons.how_to_vote, '/chain8-node/votes'),
        _NavItem('Day closes', Icons.pie_chart, '/chain8-node/day-closes'),
      ],
    ),
    _NavItem(
      'Issuer',
      Icons.request_quote,
      '/chain8-issuer',
      children: [
        _NavItem('Overview', Icons.dashboard, '/chain8-issuer/overview'),
        _NavItem('Requests', Icons.assignment, '/chain8-issuer/requests'),
        _NavItem('Claims', Icons.description, '/chain8-issuer/claims'),
        _NavItem('Funding', Icons.account_balance, '/chain8-issuer/funding'),
        _NavItem('Daily limits', Icons.speed, '/chain8-issuer/limits'),
        _NavItem('Settings', Icons.settings, '/chain8-issuer/settings'),
      ],
    ),
    _NavItem(
      'Reserve',
      Icons.savings,
      '/chain8-reserve',
      children: [
        _NavItem('Overview', Icons.dashboard, '/chain8-reserve/overview'),
        _NavItem('Pinned closes', Icons.push_pin, '/chain8-reserve/closes'),
        _NavItem('Valuations', Icons.balance, '/chain8-reserve/valuations'),
        _NavItem(
          'Reserve classes',
          Icons.category_outlined,
          '/chain8-reserve/classes',
        ),
        _NavItem(
          'Attestations',
          Icons.fact_check,
          '/chain8-reserve/attestations',
        ),
        _NavItem('Settings', Icons.settings, '/chain8-reserve/settings'),
      ],
    ),
    _NavItem(
      'Regulatory',
      Icons.gavel,
      '/chain8-regulatory',
      children: [
        _NavItem('Overview', Icons.dashboard, '/chain8-regulatory/overview'),
        _NavItem('Filings', Icons.upload_file, '/chain8-regulatory/filings'),
        _NavItem(
          'Incidents',
          Icons.report_problem_outlined,
          '/chain8-regulatory/incidents',
        ),
        _NavItem(
          'Significant changes',
          Icons.event_note,
          '/chain8-regulatory/changes',
        ),
        _NavItem(
          'Complaints',
          Icons.feedback_outlined,
          '/chain8-regulatory/complaints',
        ),
        _NavItem('Policies', Icons.policy, '/chain8-regulatory/policies'),
        _NavItem(
          'Retention records',
          Icons.archive_outlined,
          '/chain8-regulatory/records',
        ),
        _NavItem(
          'Registry',
          Icons.account_tree_outlined,
          '/chain8-regulatory/registry',
        ),
        _NavItem('Settings', Icons.settings, '/chain8-regulatory/settings'),
      ],
    ),
    _NavItem('Settings', Icons.settings, '/settings'),
  ];
}

class _Sidebar extends StatelessWidget {
  final String route;
  final void Function(String) onNavigate;
  final String appName;
  final String logoUrl;
  final BffAuthProvider? auth;
  final bool collapsed;
  final VoidCallback onToggleRail;

  const _Sidebar({
    required this.route,
    required this.onNavigate,
    required this.appName,
    required this.logoUrl,
    required this.auth,
    required this.collapsed,
    required this.onToggleRail,
  });

  @override
  Widget build(BuildContext context) {
    final rail = Theme.of(context).colorScheme.surface;
    if (collapsed) {
      return Material(
        color: rail,
        child: Column(
          children: [
            SidebarBrand(
              logoUrl: logoUrl,
              appName: appName,
              fallbackIcon: Icons.account_balance,
              collapsed: true,
              onToggle: onToggleRail,
            ),
            const Divider(),
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(vertical: Sentin8Spacing.sm),
                children: [
                  for (final item in _Chain8Nav.items)
                    _SimpleNavItem(
                      item: item,
                      route: route,
                      onNavigate: onNavigate,
                      collapsed: true,
                      sectionActive: route.startsWith(item.route),
                    ),
                ],
              ),
            ),
            if (auth != null) ...[
              const Divider(),
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: Sentin8Spacing.xs),
                child: UserMenu(auth: auth!, collapsed: true),
              ),
            ],
          ],
        ),
      );
    }
    return Material(
      color: rail,
      child: Column(
        children: [
          SidebarBrand(
            logoUrl: logoUrl,
            appName: appName,
            fallbackIcon: Icons.account_balance,
            onToggle: onToggleRail,
          ),
          const Divider(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: Sentin8Spacing.lg),
              children: [
                for (final item in _Chain8Nav.items)
                  if (item.children != null)
                    _ExpansionNavItem(
                      item: item,
                      route: route,
                      onNavigate: onNavigate,
                    )
                  else
                    _SimpleNavItem(
                      item: item,
                      route: route,
                      onNavigate: onNavigate,
                    ),
              ],
            ),
          ),
          const Divider(),
          if (auth != null) UserMenu(auth: auth!),
        ],
      ),
    );
  }
}

class _SimpleNavItem extends StatelessWidget {
  final _NavItem item;
  final String route;
  final void Function(String) onNavigate;
  final bool collapsed;
  final bool sectionActive;

  const _SimpleNavItem({
    required this.item,
    required this.route,
    required this.onNavigate,
    this.collapsed = false,
    this.sectionActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final selected = route == item.route || sectionActive;
    if (collapsed) {
      return Semantics(
        button: true,
        selected: selected,
        label: item.label,
        child: Center(
          child: IconButton(
            icon: Icon(
              item.icon,
              size: 22,
              color: selected ? Theme.of(context).colorScheme.primary : null,
            ),
            tooltip: item.label,
            onPressed: () => onNavigate(item.route),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: ListTile(
        leading: Icon(
          item.icon,
          size: 20,
          color: selected ? Theme.of(context).colorScheme.primary : null,
        ),
        title: Text(
          item.label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        selected: selected,
        onTap: () => onNavigate(item.route),
      ),
    );
  }
}

class _ExpansionNavItem extends StatefulWidget {
  final _NavItem item;
  final String route;
  final void Function(String) onNavigate;

  const _ExpansionNavItem({
    required this.item,
    required this.route,
    required this.onNavigate,
  });

  @override
  State<_ExpansionNavItem> createState() => _ExpansionNavItemState();
}

class _ExpansionNavItemState extends State<_ExpansionNavItem> {
  bool? _expanded;

  @override
  Widget build(BuildContext context) {
    final expanded = _expanded ?? widget.route.startsWith(widget.item.route);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(widget.item.icon, size: 20),
                const SizedBox(width: 12),
                Text(widget.item.label, style: Sentin8Text.bodyMedium),
                const Spacer(),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (expanded)
          for (final child in widget.item.children!)
            Semantics(
              button: true,
              selected: widget.route == child.route,
              label: child.label,
              child: InkWell(
                onTap: () => widget.onNavigate(child.route),
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 56,
                    right: 16,
                    top: 8,
                    bottom: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(child.icon, size: 16),
                      const SizedBox(width: 8),
                      Text(child.label, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _PageContent extends StatelessWidget {
  final String route;
  final void Function(String) onNavigate;

  const _PageContent({required this.route, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    if (route == '/settings' || route == '/') {
      return const SettingsPage();
    }
    // The route is `/{service}/{page}`; the first segment is the service
    // proxy subdomain and the rest is the admin page route the service
    // publishes.
    final trimmed = route.replaceFirst('/', '');
    final slash = trimmed.indexOf('/');
    if (slash <= 0) {
      return const Center(child: Text('Page not found'));
    }
    final service = trimmed.substring(0, slash);
    var page = trimmed.substring(slash + 1);
    Map<String, dynamic>? extraProps;
    if (page.contains('?')) {
      final uri = Uri.parse(page);
      page = uri.path;
      for (final entry in uri.queryParameters.entries) {
        extraProps ??= <String, dynamic>{};
        extraProps[entry.key] = entry.value;
      }
    }
    return Chain8SduiPage(
      service: service,
      page: page,
      onNavigate: onNavigate,
      extraProps: extraProps,
    );
  }
}
