// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Chain8:Admin
// SPDX-License-Identifier: Apache-2.0

// Chain8:Admin auth provider - re-exported from the shared Sentin8 package.
export 'package:sentin8/sentin8.dart' show AppUser, AuthState, BffAuthProvider;

import 'package:sentin8/sentin8.dart';

/// Local alias for the shared BFF auth provider.
typedef AuthProvider = BffAuthProvider;
