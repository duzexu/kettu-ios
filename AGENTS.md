# AGENTS.md

Guidance for coding agents working in this repository. `CLAUDE.md` imports this file, so edit this one and keep a single source of truth.

## Project

Kettu for iOS & iPadOS is the native SwiftUI mobile companion for [Kettu](https://github.com/KettuAI/Kettu). On this branch the app, share extension, notification service and local Swift package target iOS 15.0. The widget extension, including Live Activity views, requires iOS 17.0. Control widgets require iOS 18.

- **Structure**: `Kettu.xcodeproj` with the main `Kettu` app target, `KettuWidgets`, `KettuShare`, and `KettuNotifications` extensions, plus the local Swift package `Packages/KettuKit` (`KettuKit`, `KettuHighlight`, `KettuTerminal`, `KettuP2P`).
- **Build & test**: See [docs/development.md](./docs/development.md) for Xcode setup, simulator pairing, asset generators, and TestFlight release steps, and [docs/performance.md](./docs/performance.md) for session benchmarks.
- **Core tests**: Run `swift test --package-path Packages/KettuKit` after protocol, cache, model, or highlighting changes.
- **Test scope**: Keep tests focused on core boundaries only: Noise/encryption, relay/direct transport, pairing/discovery, push/Live Activity, account OAuth/scope, app/terminal lock, diagnostics, GenUI/artifact/file-link security, protocol decoding, rewind, and thread state. Do not add unit tests for SwiftUI layout, animations, icons, scroll/focus plans, accessibility copy, or presentation helpers.
- **Formatting**: Run `swift format -i -r Kettu KettuWidgets KettuShare KettuNotifications Packages/KettuKit` before committing.

## Maintaining iOS 15–17 support

- Read the [compatibility rules](./docs/ios15/strategy.md) and [update plan](./docs/ios15/plan.md) before bringing in upstream changes. Compare the last integrated upstream commit with the selected new commit and the working tree. Include renamed, deleted and untracked files, extension entry points, resources and callers of shared components. The original upstream tag is `v0.0.10+52`.
- Search the [control reference](./docs/ios15/controls.md) by original API or purpose. Check the definition and a live caller in the same target. Reuse the original page, routes, bindings and callbacks. Adapt the smallest unavailable UI primitive, preserve native behavior on newer systems and update the reference when shared helpers change.
- Preserve business logic, model ownership, permissions, persistence, authentication, networking and error handling. Existing non-UI bridges are scoped to their original uses. Get specific approval before extending that scope, replacing custom animations, adding targets or dependencies, or changing signing or entitlements.
- Follow the original route through deferred content, modifiers, menus, sheets and dismissal. Verify affected callers with equivalent data. Track source review, builds, simulator interactions and device checks separately. Test default launch without overrides and use an already onboarded device for subsequent flows.
- Keep build logs, screenshots, test packages and per-run checklists outside the repository. Use incremental Debug builds during iteration and the normal optimized Release configuration for release packages.

## Conventions

- **License & third-party code**: Licensed under [AGPL-3.0](./LICENSE) with the App Store and Apple platform SDK exception in [LICENSE-EXCEPTION](./LICENSE-EXCEPTION). Check third-party licenses before reusing code; do not pull in GPL/AGPL code from external projects without compatible exception terms.
- **Comments & commits**: Code comments, commit messages (Conventional Commits 1.0.0), and pull requests are in English, except localized user-facing copy and `README.zh-CN.md`.
- **Docs**: Keep `README.md` and `README.zh-CN.md` in sync; keep implementation docs in `docs/` up to date with code changes.
- **Signing & releases**: Never commit Apple Team IDs, provisioning profiles, certificates, or App Store Connect API keys. Uploading builds to TestFlight or the App Store is a maintainer gate.
