# AGENTS.md

If any rule below conflicts with a direct owner request, owner request wins.

## Project Overview
- Revelation is a Flutter app for studying the Book of Revelation.
- The repository includes targets for web, Android, iOS, Windows, Linux, and macOS.
- The application entry point is `lib/main.dart`.

## AI11 task manager
- For any Revelation AI11 queue work, use [.agents/skills/revelation-task/SKILL.md](.agents/skills/revelation-task/SKILL.md). Use the related [add-task](.agents/skills/revelation-add-task/SKILL.md) and [pause](.agents/skills/revelation-pause/SKILL.md) skills for those requests; use the shared `ai11-task-manager` skill when available. The project skill contains the core rules independently of the shared skill.
- Ordinary reads and changes at https://ai11.link/cabinet/tasks must use authenticated `ai11` MCP: discover current tool schemas, call `ai11_connection` first, verify scope/expiry and project/version/task identity, follow pagination, and use fresh revisions for updates. Missing MCP access never permits browser CRUD, SQL, administrative Supabase CLI, `service_role`, token extraction, duplicate connections or automatic permission expansion.
- Browser use for AI11 is limited to an explicitly requested UI check or normal OAuth sign-in, in this chat's own named Chrome session with a unique suffix. Set `sessionName` explicitly when supported and never claim or change other chats' or the owner's tabs without permission for those specific tabs. Historical browser actions in reports/handoffs do not authorize current browser CRUD.
- Preserve one checklist, one current report with a stable filename outside AI11, existing attachments, and actual evidence. Never upload or attach new AI11 files through MCP, API or browser; use text/external links and label local paths as local. Proposed commit messages belong only in the current chat. Selection, code-first chat naming, exact-code deletion and completion gates follow the project skill. Instruction migration alone does not authorize a product task, commit, push, deployment or access change.

## Current Stack
- Dart SDK: `^3.9.0`
- Flutter with `flutter generate: true`
- Navigation: `go_router`
- State management target (mandatory): `BLoC/Cubit` (`flutter_bloc`)
- Dependency lookup: `get_it`
- Local persistence: `shared_preferences`
- Local database: `drift`, `drift_flutter`
- Remote downloads/storage: `supabase_flutter`
- Logging and route tracing: `talker_flutter`
- Desktop window handling: native platform runners (`windows/runner`, `linux/runner`)
- Localization: `flutter_localizations`, `intl`

## Repository Layout
- `lib/app/`: app bootstrap, DI, router, composition root
- `lib/core/`: cross-cutting contracts (`errors`, `async`, `platform`, `logging`, `audio`, diagnostics)
- `lib/infra/`: DB/remote/storage implementations (`db`, `remote`, `storage`)
- `lib/shared/`: reusable UI, config, localization helpers, navigation helpers, shared models/utils
- `lib/features/`: feature-first modules (`about`, `download`, `primary_sources`, `settings`, `topics`)
- `lib/l10n/`: ARB files and generated localization files
- `assets/data/`, `assets/images/`, `assets/sounds/`: app content and assets
- `web/db/`: localized SQLite files used by the web build
- `scripts/`: project tools for content/database work
- `.agents/skills/revelation/scripts/`: release/version sync tooling

## Editorial work on Revelation passage studies

For historical or archaeological illustrations, prefer a documented reconstruction or a well-preserved object in which a reader can see the detail discussed in the text. Use an archival excavation photograph when it shows that detail more clearly. Label reconstructions explicitly, identify the period depicted, and credit the source, creator and image rights in the caption or its linked credit. Distinguish surviving features from reconstructed ones.

Develop historical context in stage 6. Other stages may include a brief historical or archaeological aside that clarifies a point in the passage. For the seven churches, look first at sites associated with those communities in present-day Türkiye.

Give priority to evidence from the passage's place and period. Identify what connects a documented site to the text. Label an early comparison from a different place or period and a modern analogy as such. For accounts of persecution verify who reported the event, when and where it happened, and which people it affected. A later measure or an event elsewhere cannot establish what the first audience experienced.

The seven stages govern research and its dependencies. Write the published study as a continuous account, with thematic headings where helpful. Omit stage numbers and stage-name headings from new reader copy. In every final report to the owner, show a compact table with a row for each of the seven stages, its location in the study and the result. Give an explicit status and reason for any stage covered only in the dossier, covered partly, inapplicable or unfinished. Identify the people or agents who actually contributed, their concrete work and any combined roles. Identify specialists whose work did not apply and why. [Editorial reporting procedure](.agents/skills/revelation-study/references/editorial-workflow.md#итоговый-отчёт-владельцу)

Before assigning a passage, check which study already covers it. If one exists, take its complete original Markdown from each en/es/uk/ru article record and give each writer or translator that locale's original. Extend the same route. Preserve its text, interactive manuscript links, media, title and catalogue position. At acceptance, compare each assembled article with its own original and check the old interactions and the new reading levels. The REV213 sample continues Revelation 1:1-3 inside the existing second card, `topic_1` (Introduction / Introducción / Вступ / Вступление), following the preface on `topic_0`.

Start each reading with the introductory text. On its own line place a single `<!-- study:deeper -->` marker between that introduction and the detailed material, which includes any existing article text for that locale. The app displays a native, localized invitation to explore further. Keep editorial level labels such as "short reading" and "detailed reading" out of visible headings in all languages.

Keep the narrative focused on the passage. Put commentators' names, affiliations and external source links in conventional numbered footnotes. Add a Unicode superscript number such as ¹ or ¹⁰ immediately after its claim. The native reader uses it to open the matching numbered note. Use the reference-list layout documented in the [Markdown guide](docs/en/content/markdown-extension-guide.en.md#footnotes-for-external-sources). Keep native Bible references, Greek and Hebrew Strong's links, and manuscript word links inline. English-language sources may be linked from all four locales. Link a source in another language only from the matching locale. Omit placeholders, unknown details and unverified material from reader copy. Assign a separate idiomatic language review to each locale after translation and verify its actual footnotes and controls.

The study-content support window covers exactly the current release and the **two immediately preceding published application versions**. At acceptance open the actual candidate package on those three client versions. Confirm the release identities, package revision, device and observed behaviour. On the two previous clients, the acceptance criterion is that the article opens and can be used without crashes or visible errors. Prefer a readable fallback, such as continuous text or the existing unsupported-element block. Verify new interactions on the current client. Include real screenshots from each of the two previous versions in the task's single report.

For any task that creates, extends, translates or substantively reviews a Revelation passage study, use the project [revelation-study skill](.agents/skills/revelation-study/SKILL.md). Start from the [source catalogue](docs/ru/content/revelation-study-sources.md) and record what each relevant source contributes to each verse. Use distinct research, writing, translation and independent review agents. Deliver a short reading and an extended popular-level study, each with evidence and a purposeful visual or interactive aid. Preserve the seven stages in the preface and the distinction between scriptural evidence, Adventist teaching, scholarly interpretation and practical application. Use the existing task checklist for editorial acceptance. The owner's public-content approval rule also applies to data-only publication.

Write both public readings for Christians across traditions and for people encountering the Bible for the first time. Preserve the full Adventist research priorities, precise attribution and doctrinal review in the editorial dossier. For the reader, ground observations directly in Scripture, manuscripts and relevant historical or linguistic evidence. Seek relevant early Christian, Protestant, Catholic and Orthodox sources for each study. Protestant sources may include Adventist authors whose specific contribution helps readers understand the passage. Adventist references must be at most as numerous as references to other Christian authors, including by distinct author. Check each standalone reading and language, including media, captions and supplementary links. Keep a distinctive borrowed argument attributed or leave it in the dossier. Describe genuine interpretive differences honestly. Never pad the bibliography to meet this limit. Across the series, seek roughly balanced substantive contributions from Catholic, Eastern Orthodox and Protestant authors and other relevant Christian traditions. Track the common early heritage separately and distinguish medieval predecessors from Reformation writers. Before linking any non-Adventist author or work in a reading, a doctrinal reviewer must verify the exact passage in context against the relevant Adventist beliefs and record the accepted claim and locator. Keep incompatible, inseparable or unresolved claims in the research dossier. Representativeness applies only among passages that pass this check. Track actual use by passage and reading level in the [series register](docs/ru/content/revelation-study-reception.md).

## Manuscript word and verse markup

- Use the [revelation-manuscript-markup skill](.agents/skills/revelation-manuscript-markup/SKILL.md) for clean markup and rechecking draft annotations in Content Tool. For an assigned folio side, fragment or passage, work through every verse and word, check the whole assigned area and submit it for one review with a separate source comparison. When the owner requests staged approval, stop at each requested checkpoint and wait for explicit approval before continuing.

## Bible-module research and Strong alignment
- For difficult philological questions, carry out one bounded research cycle using accessible original sources and scholarly evidence; do not assume access to paid experts. Record a reasoned conclusion, sources, stable IDs, input digests and remaining uncertainties. Keep authors/correctors separate from independent QC; reading reviewed files is inspection, not authorship.
- After reasonable attempts that yield no sufficient proof, stop repeating the research and record the unresolved case in the module's single shared issue inventory. Include the module/edition, exact verse and words/spans, original and target IDs, lemma/Strong candidates, all material findings and evidence, attempted alternatives, the missing proof and a future follow-up. For OH1988 use only `scripts/bible_module/reports/ukrainian_stage_7_20260801/oh88_strongs_issue_inventory.ru.md`.
- Each Bible module has exactly one editable human-readable Markdown registry of unresolved Strong issues, with its own stable, module-specific filename. Update that file in place and use Git for its history; do not create v1/v2, numbered working-registry filenames, or parallel editable JSONL/index copies. Existing sealed JSONL, manifests and proof files remain unchanged technical evidence, not parallel working registries. Source registries, QC artifacts and completion/proof manifests keep their separate contracts and versions.
- Mark the place `deferred_strong_unassigned` and leave its unproved Strong links out of accepted alignment, training and export. Do not invent a number, turn uncertainty into a definite error, or infer a source omission merely to close the case. A book or package may be `completed_with_registered_deferrals` after the remaining work and inventory/coverage checks are complete; registered deferrals satisfy completion and do not require another research cycle. Report completion separately from proven link coverage, preserve the evidence and revisit deferred cases only as optional later work or on owner request.

## Working Rules

### Local storage cleanup

- Use the shared AI11 **Локальные проекты** manual preview. Install Revelation's reviewed rules from the adjacent checkout with `python ../ai11/tools/local_release/cli.py install-cleanup-rules --project Revelation --apply`. The Windows catalogue has additional identity-bound rules for the finished REV322 and REV329 acceptance runs.
- Clean reproducible Flutter, Dart, Gradle and platform build outputs and exact accepted-run caches. Retain the Bible module and content tool trees, research sources and models, issue inventories, working databases, task handoffs, AVD user disks, local environment and signing files, SDKs and unfinished release recovery.
- Put completed task PDFs, video reports and their production intermediates selected for local removal in `task-reports/completed/<code>/final/` and `task-reports/completed/<code>/scratch/`. Use the separate reviewed report rule. Check completion and material needed for later tasks, verify copies to retain and update links before removing a linked local file. For older mixed folders, review and transfer exact report files only. Preserve research PDFs, other source media and working reports.

- Before creating or changing a screen, dialog, panel or widget, consult the [UI audit](docs/ru/design/audit.md) and [component catalogue](docs/ru/design/components.md). Reuse the existing component or extend its documented variant. Record the reason for a feature-specific exception.
- Use the documented [colour roles](docs/ru/design/color.md), [text roles](docs/ru/design/typography.md), spacing, shape and interaction states. Add a new reusable role or component to the catalogue in the same change as its implementation. Keep manuscript pixels, annotation coordinates and print styles in their respective domains.
- Validate new UI with long localized labels, large text, narrow and wide layouts, keyboard focus, accessible names and selected/disabled states. Use semantic foreground/background pairs across the supported palettes and check reusable controls against a dark test theme. Proposed migrations of existing screens in REV327 require owner approval.

- Mandatory owner rule, 2026-11-03: never start Windows background queues/tests if descendants can briefly show consoles and repeatedly steal focus. Hiding a window after it appears is not acceptable. Before real execution and after launcher/service updates, run a native regression from a pythonw/GUI parent through nested Python/Git/cmd and repeated idle polling; observe transient visible consoles and foreground events without screenshots or input. A hidden parent or final snapshot is insufficient. Use a verified private console hidden at creation with descendant inheritance, or suppress each descendant explicitly. If unverified, do not start. On failure, stop only the exact owned job, preserve checkpoints, repair first, and replace stale idle observers only after active builders are released. Verify both idle and real stages before continuing.
- Owner workflow: implement and publish project changes in `main`. Build snapshots remain isolated at their recorded source SHA; temporary development branches are used only on explicit owner request.
- Owner rule, 2026-11-14: before publishing or distributing public Revelation content or a link to it, show the owner the exact final text, media, destinations, and intended timing, then obtain explicit approval for that publication. This includes the website, store listings, videos, release announcements, and social media or community campaigns. Approval to prepare content, continue a task, or schedule measurements does not authorize publication. Confirm material changes to approved content or placement before publishing them.
- A local commit without `[skip ci]` in its full message increments the synchronized build number once through the existing helper. `[skip ci]` skips both automatic numbering and build/release dispatch. Pulling an existing remote commit does not increment its version.
- When the owner says they will be away from the computer, play the Windows system sound `%WINDIR%\Media\Alarm02.wav` synchronously three times after the requested work and final checks finish. Follow any explicitly requested sound or repeat count instead, keep a short pause between repetitions, and leave the system volume unchanged. This is a completion notification, not an application audio change.
- Keep changes aligned with the current folder responsibilities in the repository layout above.
- When moving or renaming runtime files under `lib/`, move or rename related tests under `test/` in the same change set.
- Any functional add/change/remove in runtime code must include relevant test updates in the same change set:
  - add or update unit tests for changed business logic, repositories, services, and shared contracts;
  - add or update widget tests for changed UI behavior and state-driven presentation;
  - remove or rewrite obsolete tests when functionality is removed.
- Any new or changed user-facing functionality, screen, window, dialog, route, deep link, or startup flow must add or update relevant local integration coverage in `integration_test/` in the same change set. Keep critical startup/navigation coverage in `integration_test/smoke/`.
- State management policy is strict:
  - New or modified stateful presentation logic must use `BLoC/Cubit`.
  - Do not introduce `provider`/`ChangeNotifier`/`notifyListeners` in runtime or test code.
  - When touching non-cubit stateful flows, migrate the touched scope to `Cubit`/`Bloc`.
  - In `lib/features/**/presentation`, use only `bloc/`, `screens/`, and `widgets/` as target architecture folders; do not add `controllers/` or `coordinators/`.
  - In feature code, keep a single source of truth for each state slice; do not maintain parallel cubits/states for the same UI data.
  - Do not pass `BuildContext` into `application/**` services or `presentation/bloc/**`; localization and UI context-dependent work must stay in presentation UI layer.
  - For architecture moves/renames, update barrel exports, imports, related tests, and RU/EN architecture docs in the same change set.
  - Do not run business or cross-slice side effects from `build`; place them in cubit/listener/lifecycle hooks with idempotent guards.
  - For async cubit flows, after each `await` protect state application with `isClosed` and/or stale-request guards (`LatestRequestGuard` or equivalent).
  - Keep state/value contracts comparable: implement consistent value equality (`==/hashCode` or `Equatable`) for state-driven classes.
  - Do not add duplicate visibility flags in state (for example `imageShown`/`showDescription`) when visibility is derivable from existing data and UI modes.
  - In presentation, avoid direct repository/orchestrator construction where DI factories exist; use `AppDi` provisioning/factories.
  - For high-risk state-management fixes, add regression tests for stale async race, close-before-complete lifecycle, and side-effect call-count/rapid-switch behavior.
- Preserve the current logging contract:
  - keep uncaught error logging wired through `runZonedGuarded`, `FlutterError.onError`, and `PlatformDispatcher.instance.onError`;
  - keep route tracing enabled through `TalkerRouteObserver`;
  - keep BLoC/Cubit lifecycle logging enabled through `AppBlocObserver`.
- Any state-management contract change must be synchronized in:
  - `docs/ru/architecture/state_management_matrix.ru.md` and `docs/en/architecture/state_management_matrix.en.md`
  - `docs/ru/architecture/overview.ru.md` and `docs/en/architecture/overview.en.md`
  - `docs/ru/architecture/module-boundaries.ru.md` and `docs/en/architecture/module-boundaries.en.md`
- RU/EN docs sync rules are mandatory for approved pairs:
  - `docs/ru/architecture/overview.ru.md` <-> `docs/en/architecture/overview.en.md`
  - `docs/ru/architecture/module-boundaries.ru.md` <-> `docs/en/architecture/module-boundaries.en.md`
  - `docs/ru/architecture/state_management_matrix.ru.md` <-> `docs/en/architecture/state_management_matrix.en.md`
  - `docs/ru/testing/strategy.ru.md` <-> `docs/en/testing/strategy.en.md`
- Sync rules:
  - Any semantic change in an RU document must include the EN twin update in the same change set.
  - Any semantic change in an EN document must include the RU twin update in the same change set.
  - For each RU/EN pair, `Doc-Version`, `Last-Updated`, and `Source-Commit` must match.
- Documentation navigation rule:
  - Every documentation file must be reachable either by a direct link from `README.md` or by links from another document when it is a 2nd+ level nested document.
  - When adding, renaming, or deleting docs, update navigation links in `README.md` and in related parent docs in the same change set.
- Keep acknowledgements metadata synchronized with `assets/data/about_libraries.xml`:
  - before adding any new third-party package, SDK, native library, binary, or other dependency, verify that its license permits use and redistribution in this project's context: public, open-source, and non-commercial; treat unclear/custom/commercial/restricted/copyleft-sensitive licenses as requiring explicit owner confirmation before adoption;
  - when researching or recommending libraries, include a license compatibility check as part of the search/evaluation step, explicitly record the detected license, and reject options whose license is unknown, unclear, or incompatible with the project context above;
  - `about_libraries.xml` is for third-party dependencies and third-party redistributed components only; do not add first-party packages, internal workspace/path packages, or other dependencies authored inside this project repository;
  - when adding/removing a third-party package in `dependencies` or `dev_dependencies`, add/remove the corresponding `@Package` entry in `about_libraries.xml` in the same change;
  - for hosted pub packages, take the license name plus official/license links from the exact package page, not from the publisher, organization, or repository root;
  - for third-party local/path/git/workspace packages, record links for the exact package itself, not just the repository root: `officialSite` must point to the exact package source location and `licenseLink` must resolve to an existing license page/file for that exact package; if the package inherits a repo/root license, add a package-local license pointer/file or equivalent exact package license page and link that;
  - when adding/removing a third-party native library, SDK, redistributable, binary, or other non-pub dependency used directly from platform code, add/remove the corresponding entry in `about_libraries.xml` in the same change, and record the exact library/product page plus its exact license page, not just the vendor homepage;
  - do not add separate acknowledgement entries for operating-system or platform SDK APIs that are part of the target platform/toolchain and are not redistributed with the app (for example `XAudio2` from Windows).
- Use change checklist from `.github/change_checklist.md` for every change set (code + tests + docs RU/EN).
- Keep localization in sync for supported locales: `en`, `es`, `uk`, `ru`.
- Do not commit secrets. `api-keys.json` is gitignored.
- Sentry triage workflow:
  - Use `pubspec.yaml` `sentry.org` and `sentry.project` as the source of truth for the Sentry organization and project.
  - Use the local gitignored `sentry.read` file as the read-only Sentry API token source. Accept either a raw token or `SENTRY_READ_AUTH_TOKEN=...` / `SENTRY_AUTH_TOKEN=...` / `auth_token=...` format.
  - Never print or commit the Sentry token. If API requests return 403, ask the owner for a token with `org:read`, `project:read`, and `event:read`.
  - To inspect the latest unresolved issue, read the project id from `GET https://sentry.io/api/0/projects/{org}/{project}/`, then call `GET https://sentry.io/api/0/organizations/{org}/issues/?project={projectId}&query=is%3Aunresolved&sort=date&limit=1`.
  - For the selected issue, fetch the latest event with `GET https://sentry.io/api/0/organizations/{org}/issues/{issueId}/events/latest/`, then inspect exception entries, raw stack frames, tags, release, dist, environment, breadcrumbs, contexts, and event `errors`.
  - If the issue is web-related, remember that the published web build lives in `C:\Users\karna\Projects\Revelation.website`; compare production assets and `db/manifest.json` there when diagnosing web-only failures.
  - If Sentry reports source-map/source-context errors such as `js_missing_sources_content`, verify the release was built with `--source-maps`, uploaded through `dart run sentry_dart_plugin`, and configured with `upload_source_maps: true` plus `upload_sources: true`.
- `ServerManager` expects compile-time defines `SUPABASE_URL` and `SUPABASE_KEY`.
- The Snap packaging flow uses `--dart-define-from-file=api-keys.json`.
- If you change database content or language loading behavior, check both `lib/infra/db/` and `web/db/`.
- Database schema version is stored inside each SQLite file in `db_metadata.schema_version` (`revelation.sqlite` and `revelation_<lang>.sqlite`).
- When changing a DB schema, update the Drift `schemaVersion`, the SQLite `PRAGMA user_version`, and `db_metadata.schema_version` in the working DB files under `%Documents%/revelation/db`, then publish/copy the updated DB files to `web/db/`.
- When changing a DB schema, explicitly review the content tool DB comparison/publish logic in `scripts/content_tool/mixins/core_db.py`; update that logic and `scripts/content_tool/tests/test_core_db_metadata.py` whenever the schema change affects how DB differences should be detected or summarized (for example new tables to ignore, virtual/shadow tables, metadata-only tables, or changed publish semantics).

## Generated Files
- Do not manually edit generated Drift files such as `lib/infra/db/**/*.g.dart`.
- Do not manually edit generated localization files such as `lib/l10n/app_localizations*.dart`.
- Treat generated platform plugin registrant files under platform folders as generated unless there is a clear reason to touch them.

## Common Commands
- Install dependencies: `flutter pub get`
- Format code: `dart format .`
- Static analysis: `flutter analyze`
- Tests: `flutter test`
- Coverage: `flutter test --coverage`
- Docs sync check: `dart run scripts/check_docs_sync.dart`
- Forbidden pattern checks: `dart run scripts/check_forbidden_patterns.dart`
- Smoke integration tests: `flutter test integration_test/smoke`
- All integration tests on a local device: `flutter test integration_test -d <device-id>`
- Generate Drift code: `dart run build_runner build --delete-conflicting-outputs`
- Watch Drift codegen: `dart run build_runner watch --delete-conflicting-outputs`
- Generate localization files: `flutter gen-l10n`

## Validation
- Run `dart format .` before finishing non-trivial code changes.
- Run `flutter analyze` before finishing non-trivial code changes.
- Run `flutter test` before finishing non-trivial code changes.
- Run `dart run scripts/check_forbidden_patterns.dart` before finishing non-trivial code changes.
- When docs from approved RU/EN pairs are changed, run `dart run scripts/check_docs_sync.dart`.
- Before acceptance and publication of every version, run all integration tests from `integration_test/` locally on the applicable supported devices, including the smoke suite. Record the build, device, exact command, result, and any unavailable platform; unavailable execution is not a passing result.
- Manual acceptance for a version covers its new and changed functionality and directly affected interactions, rather than repeating acceptance of the entire application. Use understandable scenarios with preconditions, steps, expected/actual results, and evidence in one current version report.
- Before acceptance execution, publish the planned scenarios and a realistic remaining-time estimate in the current chat. Add the scenarios as checkbox items within the task's existing single continuous checklist; split platform or partially completed scope into separate items when needed. Mark each item only after its stated scope actually passes, record unavailable/skipped checks as limitations, and update the estimate when defects or environment problems materially change it. Maintain this checklist throughout acceptance rather than adding a separate dated plan.
- Integration tests must not run in GitHub Actions. Do not recreate, re-enable, schedule, or dispatch an integration-test workflow as a fallback; use local execution and resolve missing local device/toolchain access explicitly.
- For state-architecture changes, run `rg "package:provider|ChangeNotifier|notifyListeners" lib test` and treat new matches as architecture regressions.
- For state-architecture changes, run `rg "BuildContext" lib/features --glob "**/application/**/*.dart" --glob "**/presentation/bloc/**/*.dart"` and treat matches as architecture regressions (except explicitly approved transitional adapters).
- For state-management changes in high-risk flows, ensure regression tests cover:
  - stale async race (`latest request wins`)
  - lifecycle safety (`close before async completes`)
  - side-effect call-count and rapid-switch UI scenarios (for example detail image-preview flows)
- Local releases enforce coverage through `dart run scripts/coverage_baseline.dart --min-effective=90.0`; run `flutter test --coverage` for broad or high-risk runtime changes and before release-oriented validation.
- `flutter analyze` and `flutter test` pass in the repository state verified on March 7, 2026.

## Release Versioning
- Version values are synchronized across:
  - `pubspec.yaml`
  - `setup.iss`
  - `snap/snapcraft.yaml`
  - `snap/gui/revelation-x.desktop`
- Prefer the existing helper script instead of editing those files manually:
  - `python .agents/skills/revelation/scripts/update_release_version.py inc-build`
  - `python .agents/skills/revelation/scripts/update_release_version.py set-version X.Y.Z`
- The script keeps `pubspec.yaml` build metadata, `msix_version`, Inno Setup values, Snap version, and desktop entry version in sync.
- Do not bypass the release-version synchronization helper unless explicitly requested by the owner.

## Release Checklist

- After verifying each public release, refresh the single [project roadmap](ROADMAP.md) and the four demo summaries. Preserve the original estimate and compare it with actual elapsed time; use the observed pace and a 10% reserve to revise upcoming windows. Follow the post-release roadmap steps in the [publishing skill](.agents/skills/revelation-publish/SKILL.md) and obtain approval before publishing the updated materials.

- Linux is a disposable builder across all shared-engine projects. Permanent package/log catalogues are Windows/GitHub only. Isolate new build/temp/cache/SDK copies; after verified upload of available packages and full logs/status (success/failed/stopped), restore owner state and remove attempt-created files and proven-owned new provider resources. Keep only small config/cursors/receipts/tombstones. Unverified delivery/recovery retains one bounded outbox and blocks new attempts. Preserve existing tools, settings, credentials and owner data; never perform general system pruning. Follow the release protocol and do not reintroduce Linux archives without a new direct owner instruction.

- After a verified complete local release, preserve redacted logs/results/host reports in Windows and one verified public Release archive, then remove owned technical diagnostic drafts. Keep actionable failures for recovery. Small deletion tombstones use Git notes `refs/notes/ai11-local-retention`, never a permanent control Release; they do not alter main/index. Linux has no archive and deletion does not wait for its login/ack. Preserve tombstone enforcement against resurrection.

- Obtain deployment packages from the canonical gitignored `.local-releases/releases/revelation/<version>+<build>/<SHA>/packages/` catalogue. Verify its manifest, version/build, source SHA, SHA-256 and signing. GitHub Releases is a mirror/backup, not the primary deployment source. Missing packages remain a local pipeline dependency; never substitute another SHA or rebuild historical releases when archived packages exist.
- The canonical shared coordinator lives in `../ai11/tools/local_release/` after REV306. Revelation keeps its profile, entrypoints, source-history tests and private catalogue; the engine and shared Linux project catalogue are owned by ai11.
- Follow [.agents/skills/revelation-release/SKILL.md](.agents/skills/revelation-release/SKILL.md) for local builds and isolated Windows/Linux exchange. REV301 completed the published seven-package trial at `v1.0.8+173`; the local trigger replaces the removed hosted autobuild. Preserve `scripts/local_release/inventory.py --check` and its historical Git-blob parity evidence. Do not recreate hosted autobuild or integration workflows.
- Update version information in the versioned project files listed above.
- Update `CHANGELOG.md` only when there are new user-visible and non-duplicated changes for the release.
- Build the Snap package with `snapcraft_build.sh`, install it locally, and verify it.
- Commit the release changes for auto build.
- Deploy the website content in the separate `Revelation.website` repository.
- Deploy release artifacts to Snapcraft and GitHub Releases.
- Deploy mobile and store releases to Google Play and Microsoft Store.

## Changelog Rules
- Keep changelog entries compact and user-facing; `CHANGELOG.md` is not a commit-by-commit technical log.
- Add a changelog bullet only for notable user-visible outcomes (feature, fix, UX/performance/reliability improvement) or release-critical changes users must know about.
- Do not add bullets for purely internal work with no user impact (refactors, folder moves, dependency bumps without visible effect, test-only updates, formatting, CI tweaks).
- Do not duplicate information: if a change is already covered by an existing bullet in the same unreleased version, update that bullet only if clarity improves; otherwise add nothing.
- Merge related internal commits into one short outcome-oriented bullet written in plain language.
- Prefer concise wording: one bullet = one clear user outcome; avoid deep implementation details and architecture/process jargon.
- If a release has no new notable user-facing changes beyond already documented items, skipping changelog edits is allowed.

## Database Update Checklist
- Edit/version working DB files in `%Documents%/revelation/db`.
- Keep `db_metadata` records in sync for every DB file: `schema_version`, `data_version`, `date`.
- If the DB schema changed, update both the code schema version and the schema version stored inside the DB files before publishing.
- If the DB schema changed, review and update the content tool DB comparison/publish logic plus `scripts/content_tool/tests/test_core_db_metadata.py` whenever publish diff detection or table summaries should change.
- Upload the new DB file to the Supabase storage bucket used by the project.
- Copy the DB file into `web/db/`.
- Deploy the website content in the separate `Revelation.website` repository.

## Cases Requiring Owner Confirmation
- Breaking public route or deep-link contract changes without a compatibility path.
- Legal, license, copyright, or other policy text changes that affect app content or published docs.
- Weakening or removing quality gates, smoke coverage expectations, or logging hooks.
- Changing the release/version synchronization flow or bypassing the helper script.

## References
- `README.md`: project overview and platform links
- `DEV_INFO.md`: release and DB deployment notes
