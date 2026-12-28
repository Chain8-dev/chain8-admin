// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Chain8:Admin
// SPDX-License-Identifier: Apache-2.0

// Chain8:Admin services - one BFF proxy client per Chain8 service.
//
// Every call goes through Sentin8:BFF: {bff}/proxy/{service}/{path}. The app
// holds no access token; the browser session cookie is the credential and the
// BFF attaches the tenant-resolved user token server-side (DESIGN.md §2).

export 'package:sentin8/sentin8.dart' show BffApiClient, generateCorrelationId;

import 'package:sentin8/sentin8.dart';

/// The four Chain8 service proxy clients the console drives.
class Chain8Services {
  final BffApiClient node;
  final BffApiClient issuer;
  final BffApiClient reserve;
  final BffApiClient regulatory;

  Chain8Services._({
    required this.node,
    required this.issuer,
    required this.reserve,
    required this.regulatory,
  });

  /// Build the per-service BFF clients for one tenant session.
  factory Chain8Services({
    required String bffBaseUrl,
    String? csrfToken,
    String? correlationId,
  }) {
    final base = bffBaseUrl.replaceAll(RegExp(r'/+$'), '');
    BffApiClient client(String service) => BffApiClient(
          bffBaseUrl: base,
          serviceName: service,
          csrfToken: csrfToken,
          correlationId: correlationId,
        );
    return Chain8Services._(
      node: client('chain8-node'),
      issuer: client('chain8-issuer'),
      reserve: client('chain8-reserve'),
      regulatory: client('chain8-regulatory'),
    );
  }
}
