<!--
SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
SPDX-FileCopyrightText: Copyright Contributors to the Chain8:Admin
SPDX-License-Identifier: Apache-2.0
-->

# Chain8:Admin - the Chain8 operator console

> Third-party Sentin8:App application (staff-only). It uses the shared
> Sentin8 Flutter package (`sentin8/sentin8-flutter`) as a path dependency.
> For wire-level detail read `DESIGN.md`; for the business view read
> `BUSINESS.md`.

## 1. Summary

Chain8:Admin is the staff-only operator console of the Chain8 vertical. It
renders the Chain8 operator surfaces through Sentin8:BFF: chain health,
account balances, supply and day closes,
committed blocks and state roots, issuance and redemption intake with claim
state and daily limits, the reserve par test and attestations, and the
regulatory surfaces (filings, incidents, significant changes, complaints,
policies, retention records). Every call rides the BFF proxy with the staff
session; the app holds no token and no backend knowledge.

## 2. Motivation

A settlement vertical is operated by several parties: the issuer operator
runs issuance and redemption, the compliance officer monitors balances,
supply and notices, the custodian supplies reserve evidence, the
validator operator watches finality, and the regulator-facing officer
publishes reports. Each party drives the same Chain8 services; they need one
staff console that presents the protocol state and the operator actions
without embedding a token or duplicating business rules, and that follows the
sentinel platform pattern: a thin rendering client over the BFF proxy.

## 3. Architecture & High-Level Design

```mermaid
graph TD
    OP["Operator browser<br/>staff session"] --> APP["Chain8:Admin"]
    APP -->|"bootstrap: /v1/app/runtime/context"| RT["Runtime context<br/>auth domain, BFF domain, branding"]
    APP -->|"staff session cookie + CSRF"| BFF["Sentin8:BFF<br/>/proxy/chain8-*"]
    BFF -->|"user token"| NODE["Chain8:Node"]
    BFF -->|"user token"| ISS["Chain8:Issuer"]
    BFF -->|"user token"| RES["Chain8:Reserve"]
    BFF -->|"user token"| REG["Chain8:Regulatory"]
    BFF -->|"user token"| KEYS["Sentin8:Keys<br/>protocol signing boundary"]
```

The app boots from the tenant runtime context, checks the staff session
through the BFF, and renders the operator shell. The console is an SDUI
rendering host: each Chain8 service defines its own admin pages
(`GET /v1/admin/ui/{page}`) and admin data (`GET /v1/admin/{resource}`), and the
app paints them through the shared `Sentin8SduiPage`. The app carries no page
definition, no data query and no business rule; authorization is decided by
each service's Shield policy from the live session scopes, never by the app.

## 4. Key Traits and Data Structures

- `AppRuntimeContext` (from the shared package) - auth domain, BFF domain,
  tenant and instance branding.
- `BffAuthProvider` (from the shared package) - staff session state, CSRF
  token and sign-in/sign-out redirects through the BFF.
- `BffApiClient` (from the shared package) - one proxy client per service
  (`chain8-node`, `chain8-issuer`, `chain8-reserve`, `chain8-regulatory`).
- `Chain8Context` - holds the runtime context, auth and the service clients
  for the widget tree.
- `Chain8Shell` - hash-router navigation (`#/{service}/{page}`) with the
  sidebar and sign-in page.
- `Chain8SduiPage` - thin wrapper over the shared `Sentin8SduiPage`: it resolves
  the BFF client for a service subdomain and maps admin-relative navigation
  back onto the console's hash routes.
- `SettingsPage` - the one app-owned page: tenant and session posture.
- `service-registration.json` - the app listing, the declared scopes and the
  staff-mode auth posture.

## 5. Rationale, Trade-offs, and Alternatives

- **BFF only, never direct service calls.** The browser holds only the BFF
  session cookie; tokens stay server-side. The cost is one proxy hop; the
  benefit is that the browser cannot bypass the session or tenant resolution
  and no token ever reaches the client.
- **One console over five surfaces.** Operators need the protocol view across
  node, issuer, reserve and regulatory in one place. The cost is a wider
  surface; the benefit is that a party does not jump between apps.
- **SDUI rendering over duplicated page code.** The pages are data the owning
  service publishes, not code the app compiles. The cost is one fetch per page
  and a service that must describe its page; the benefit is that a page cannot
  drift from the service's own routes and validation, and the console carries
  no per-service knowledge. A page never decides whether a redemption is
  within the asset's fee cap.
- **Rejected:** direct service access from the browser, embedding an access
  token in the client, client-side business validation as the authority, and
  a customer-facing app in this repository (a holder-facing surface is a
  separate product decision).

## 6. Internal Implementation & Invariants

- The app bootstraps from the app's own origin so the TLS proxy injects the
  instance hostname; a failed bootstrap renders an explicit error page and
  never a degraded console.
- Every request rides `BffApiClient` through the BFF proxy; no request goes
  directly to a Chain8 service host.
- Every mutation carries the session CSRF header; the BFF rejects a missing or
  mismatched token.
- The app performs no authorization decision; it renders what the service
  returns and surfaces a refusal as a readable error.
- No token, secret or private key is read, stored or logged by the app.
- Sign-in and sign-out go through the BFF (`/auth/login`, `/auth/sign-out`);
  the app never collects a password.

## 7. Unresolved Questions / Future Designs

- Which operator app surfaces a holder-facing view uses, if a separate
  holder app is built, is not decided by this repository.
- Which multi-party role assignment model (per-party Auth roles, one per
  operator function) the deployment uses beyond the declared listing roles is
  runtime data.
- How the sidebar discovers each service's published pages at runtime: the
  platform's enrolled-services listing runs behind the `sys` service, which the
  application BFF blocks, so the sidebar carries the page tree compiled until a
  console-safe listing exists. The service registration remains the source of
  truth for every page definition and data endpoint.
