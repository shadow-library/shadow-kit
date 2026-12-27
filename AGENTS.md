# Agent guide — shadow-kit

Read `README.md` first. This repository is **public**, and private apps depend on it: never name a private app, its hosts or its data here.

Rules that name Accrue, Novel Forge or Reader describe apps in `apple-apps`; they stay here because they say how the shared code is meant to be used.

## Releasing

- Apps pin an exact version. A breaking change raises the minor version while the major is 0, and every consumer moves in its own commit.
- Work on both sides at once with `swift package edit` or a local path in the consumer, and never commit that path.

## Rules

- Code reused by a second app belongs in this repository, not copied between apps; app code (vault, sync and AI screens) goes in `ShadowAppShell`, which takes the app's `AppIdentity` and never names an app, its id or its vault word. Keychain and defaults names derive from `AppIdentity` and never change formula.
- `ShadowAppShell`'s user-facing strings live in its own catalogs (`Resources/*.xcstrings`, `bundle: .module`, app words as `%@`, no `extractionState`), which an app never edits; a public shell view names the app with `appIdentity(_:)`, never `.environment(\.appIdentity, …)`, which asserts on the iOS 26 runtime.
- Every app passes its own `requestGuard` to `AIServices.live` and `AIServices.demo`; the shell has no default.
- Every gate that holds an AI action for a provider, and `aiProviderSheet`'s continuation, ask `AIServices.isReadyForStandardCalls` (a usable provider and, for OpenRouter, a model for at least one pace); an action that is not ready presents `aiProviderSheet` before anything is sent and goes on only from its `onConnected` (never after the owner chose the demo); in Novel Forge a job asks only when it would start on this device (`isReady(toStart:on:)`, `ProviderGate` for job-line actions).
- OpenRouter sign-in goes only through `AIServices.signInWithOpenRouter` (PKCE S256 plus `state`) with `AppIdentity.openRouterCallback`, whose scheme `ASWebAuthenticationSession` catches; never register it in an Info.plist.
- Provider keys are written only through `AIServices.saveKey`/`removeKey`, which bump `keysRevision`; never through `AIServices.keys` directly.
- OpenRouter's model list is fetched only while OpenRouter is the chosen provider (`AIServices.loadOpenRouterModelsIfChosen` through `loadsOpenRouterModels(_:)` on a window root, `AISettingsModel.loadModelsIfChosen` from a models section on screen) or when an OpenRouter key is saved; never at launch or on opening a screen while another provider is chosen.
- Scripted answers ship only as `DemoModelProvider` behind `AIServices.demo` with the app's `DemoScript`: it reads and saves no key, sends nothing and refuses unrestricted calls, and its consent disclosures keep the owner's disclosure ids and say nothing leaves the device. The one exception is the Debug-only `AIServices.scripted` under `-ShadowUITest`: the owner's Anthropic route answered by the app's `DemoScript`, with an in-memory placeholder key saved through `saveKey`, the owner's disclosures and `OfflineTransport`, so UI tests read as the owner's app (`isDemo` false).
- Every `AboutDisclosure` line must be true of every build, route and device (worker runs, OpenRouter's onward routing, iCloud Keychain); a change to what leaves the device updates the app's About lines, its consent disclosures and its privacy manifest together.
- `THIRD_PARTY_NOTICES.md` and `ShadowAppShell`'s `Resources/ThirdPartyNotices.md` change together (a test compares them); a new third-party dependency adds its notice to both.
- Diagnostics never carry content, keys, tokens, locations, vault ids or names that identify the owner: an app's `DiagnosticsSources` summary holds only counts, flags and codes (`DiagnosticsValue`), `SyncRunRecord` only counts, instants and error codes, and a change to `summary.json`'s shape raises `DiagnosticsSummary.currentVersion`.
- A log argument diagnostics shows (text logged `.public`, a number logged without a privacy marker) is only a code, count, kind or state, never owner content, a key, a path, a location, a vault id or a name.
- A diagnostics bundle built from the demo's sources describes only the demo (`DiagnosticsSummary.isDemo`): the shell leaves out owner facts, and an app's summary leaves out owner-only facts when `ai.isDemo`.
- An error a shell screen presents with its code adopts `DomainFailure` (`ShadowStore`) where it is declared, never retroactively in an app.
- `ShadowTestSupport` is for test targets only; never link it into an app target.
- `ShadowDesignSystem`: use semantic tokens only (`ShadowColor`, `Spacing`, `Radius`), never primitives or literal colours; the library has no user-facing strings.
- Glass goes on the navigation layer only (bars, sidebars, menus, popovers, sheets), never on content. Use `.shadowGlass` and `ShadowGlassGroup`, never a hand-drawn effect.
- Tokens come from `Design/tokens.json`; run `mise run tokens` and never edit `Tokens/Generated/`.
- Catalog copy is American English with typographic apostrophes (’). Buttons, menu items and screen titles are in title case; headings inside a screen, field labels, messages and dialog questions are sentence case; one label is never written two ways, and shell copy never says "vault" (use the app's word). `mise run check:copy` (part of `lint`) enforces the spelling, apostrophes, case-only pairs and vault word.
- Ask only through `shadowAlert` and `shadowConfirmationDialog`, never SwiftUI's `alert` or `confirmationDialog`: SwiftUI colours an alert's buttons with the surrounding tint, and no accent reads on an alert's glass. A swipe that only asks has no destructive role, which would remove the row, and the question with it, before the answer.
- `@_spi(Preview)` is for preview and capture hooks (Catalog, screenshots), never for app code.
- Zip archives are read only through `ShadowCore`'s `ZipArchive` (bounded, CRC-checked, symbolic links listed so the caller can refuse them) and written by the product's own `ZipWriter` (JSON, Markdown and text deflated, everything else stored); entities go in and out of a file only through `EntityArchive` (`ShadowStore`).
- Fixtures are committed and frozen, hold no machine paths and are read only by tests; a change of behaviour edits the fixture and its test together. Nothing in this repository names, imports or cites another product's code.
- A pattern written in JavaScript syntax (prose metrics, policies, guardrails) runs only on `ShadowText`'s `JSRegex` (`Sources/ShadowText`, with `Regex/`), never on `NSRegularExpression` or Swift `Regex`.
- A remote storage provider lives in its own `ShadowSync<Name>` module that depends on `ShadowSync` (plus `ShadowNetworking` when it speaks HTTP), never inside `ShadowSync`; one that signs in with OAuth uses `OAuthSession`.
- Sync files are deleted only by the rules in `ShadowSync` (`SyncCompaction`, `SyncAdoption`, `RecoveryCopies`, and `SyncBlobCollector` for blob parts), by recorded names and never by prefix; never hand-delete under `replicas/` or `blobs/`.
- A record names a blob only by its `BlobID.description`, verbatim, in a synced field of the store whose `VaultBlobs` put it; a store's blobs live only in its `blobDirectory`.
- A store's local blob files are freed only by `SyncBlobCollector` (joined stores) or `VaultBlobs.releaseUnnamed` (never-joined stores). In Reader, blobs are put only through `ContentImporter`, under `ImportGate`, and named within that same apply.
- CloudKit is imported only in `ShadowSyncCloudKit`; everything else reaches it through the `CloudKitZoneClient` seam.
- A product's registry is built through `SyncKernelSchema.registry(version:adding:)`; app kinds never start with `_`.
- A store holding health- or activity-class kinds is opened with `backup: .alwaysExcluded` in its own directory and synced only through a provider whose class policy admits them; a product's main store admits only `[.general]`. One refused change stops a store's whole upload, so never declare a kind in a store whose provider refuses it.
- Sync locations are saved only by `SyncLocationStore` (outside every vault directory); a saved location is never replaced by another one automatically (only `SyncWiring` renews a stale folder bookmark in place). A local folder's bookmark comes only from `LocalFolderAccess`, and the folder is never inside the app's own data.
- A vault is created only by `VaultSetup.create()` (ring key inserted before `vault.json`); never write `vault.json` or ring keys by hand.
- `VaultStore.importEntities` writes only into stores holding none of the imported kinds, in the order given, and is reached from apps only through a product core's restore.
- Sync secrets live only in the stores from `SyncSecureStores` (ring keys and S3 credentials synced; device marker and OAuth tokens this-device only); never log or describe one. A recovery phrase is never stored: an app keeps at most its recipient id, and shows the words once, uncopyable and hidden while the scene is inactive.
- A keychain that refuses the build (`errSecMissingEntitlement`) is `keychainUnavailable`, never a generic failure; hosted keychain tests skip on it with a recorded reason.
- `ReadTransaction.memoized` is used only on a store that no other connection or process writes; it sees only commits through its own `VaultStore`.
- Never yield or finish an `AsyncStream` continuation while holding a lock its `onTermination` also takes: queue the deliveries in a `StreamOutbox` (`ShadowCore`) under the lock and hand them out with `StreamOutbox.deliver` after it. `mise run check:stream-locks` (part of `lint`) catches a call in a `withLock` body and one same-file helper level, not a helper in another file or deeper; a lock no `onTermination` takes is marked `// yield-under-lock: <why>`.
- Stop a run on purpose only through `AttemptRunner.interrupt(_:releasingLease:)` (`JobEngine.interrupt(job:releasingLease:)`), never by cancelling its task; hand a job between devices only through `interrupt`, `resumeHere` and `settleStoppedAttempts`.
- An automatic attempt yields to another device's live attempt started by hand (`AttemptRecord.yields(to:)`); never add a path that starts or resumes one beside it.
- Lease liveness is decided at read time against a `now`, never stored in a derived row; a read model that depends on it returns `changesAt`.
- Derived ids use `derivedID(_:_:)` with a `com.shadow.library.<library>.<purpose>` domain.
- New test suites take a `TestTimeLimit` tier (`quick`, `standard`, `property`), never a literal limit.
- Tests are named `should…`; Swift Testing tests that resolve `Color` or `Font` need `@MainActor`.
- `ShadowUITesting` is linked only into `*UITests` targets (`Project.app(includesUITests:)`, `macUITests:`), never into an app.
- `UITestMode` and the apps' `<App>UITestMode` hooks exist only under `#if DEBUG`, so a Release build never reads `-ShadowUITest*` arguments; the options contract (`UITestLaunchOptions`, `UITestProcess`, `UITestBundle` in `ShadowCore`) compiles into Release. A launch with `-ShadowUITest` (beside `-ShadowDemo` or `-ShadowUITestScenario`) never reaches the owner's data: defaults go to the app's `.uitest` suites (`AppDefaults.suite(for:)`), keychain stores are in memory, live AI sends nothing, sync is inert (`cloudkit` modes are refused, `requireInertSync`), and a disk vault lives in the temporary directory.
- `-ShadowUITestVaultKey` names one of a run's disk vaults and needs `-ShadowUITestVault disk` (`UITestVaultKey`: 1 to 96 of `a-z`, `0-9`, `.` and `-`, starting with a letter or digit). A `Flow` passes its own id, so each flow opens its own vault; a launch whose run id or key differs from the recorded one wipes it, a relaunch with the same two keeps it. Flows never name a run id, a zone or a bundle id.
- An id never goes on a child of a `.combine` or `.ignore` element (it is swallowed), and never changes visible text or a VoiceOver label.
- A shared control takes its id through its `identifier:` parameter (`ShadowSheetConfirm`, `ShadowCallout`, `shadowField(identifier:)`, `.shadowValidation(_:identifier:)`…), never a trailing `.accessibilityIdentifier` where the parameter exists; `shadow-sheet-confirm` is only the fallback of a sheet that passes none, so a sheet passes its own id.
- A confirmation dialog passes the presented value into its action (`presenting:`); never re-read state that its `isPresented` setter clears first, or the action finds nothing.
- A design rule the compiler cannot express goes in `ShadowSourceRules`, so that every app repository runs it on its own sources.

## Verifying a change

Finish with `mise run lint` and `mise run test`.
