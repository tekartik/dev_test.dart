## 1.2.3

* `run_ci --skip-flutter` (`PackageRunCiOptions.skipFlutter`) skips the packages that need flutter, so that only
  `dart` is run, i.e. on a CI without flutter: a package depending on the flutter sdk and every package of a pub
  workspace (its root included) holding one, a workspace having a single resolution. Each one is reported
  (`Skipping (--skip-flutter): ...`), none is listed by `--print-path`
* `run_ci` without flutter installed no longer fails on a pub workspace holding a flutter package (`flutter pub get`
  not found): its packages are skipped (`flutter not supported for package in ...`), as a flutter package was
* A package with another dependency from the flutter sdk than `flutter` (`flutter_test`, `flutter_driver`...) or a
  `flutter` constraint in its `environment`, and the members of a workspace whose root is a flutter package, need
  flutter too: `run_ci` runs `flutter pub get` there (it ran `dart pub get`, failing with a dart sdk without flutter)
  and skips them without flutter
* `PubIoPackage.needsFlutter`

## 1.2.2+4

* `run_ci config --skip-run-ci <path>` marks `<path>` (it marked the current folder); several paths accepted
* `run_ci --no-npm-install` also covers the node tests listed in `dart_test.yaml`
* `run_ci --help` shows the usage with paths and the `config` and `menu` commands
* Documentation and skills fixes

## 1.2.2+3

* `run_ci` runs `webdev build --offline` with `--no-pub-get` too (the build job of the shared CI workflows): webdev no
  longer runs `dart pub deps` there either
* `run_ci --recursive` (the default) applies `--ignore-sdk-constraints`, `--min-sdk` and `--max-sdk`
  (`PackageRunCiOptions.filterDartProjectOptions`) when selecting the packages, as `--no-recursive` did
* `run_ci --no-vm-test` and `--chrome-js-test` no longer run the vm tests of a Dart package without web nor node
  support (and without `dart_test.yaml`)
* `run_ci` runs `webdev build --offline` after its own pub get: webdev no longer runs `dart pub deps`, which fails on
  a dependency published without one of its workspace members
* `recursivePubPath` and `run_ci --recursive` no longer loop forever on a link to a parent folder
* `recursivePubPath(readConfig: true)` finds the transitive dependencies of a package that had no `pub get` yet
* `recursivePubPath`, `scanPubPath` and `run_ci --recursive` read 16 folders at a time instead of all at once: a large
  tree (a home folder) no longer fails with `Too many open files` (errno 24)
* `VersionBoundaries`: `>=0.5.0 <1.0.0` is no longer written `^0.5.0` (`toString`, `toYamlString`, the
  `dart pub global activate` constraint of `PubGlobalHostedPackageInstall`); `parse` accepts spaces around the
  operators (`>= 3.0.0 < 4.0.0`), such a pubspec is no longer skipped by `run_ci`
* `getDependencyObject` and `pubspecYamlGetDependencyObject` honour `kind`
* `pathPubspecGetDependencyLines` returns a single dependency line without its indentation
* `compiledExe` works in a path with spaces (the version was never read, the exe compiled on every call)
* Documentation: README getting started, libraries, platforms and common mistakes, example/example.md and doc/ up
  to date, dartdoc of the main libraries, packageRunCi, PackageRunCiOptions and recursivePubPath, skills updated

## 1.2.1+1

* `run_ci` cleans up after the tests and the build (on failure too), i.e. to free space on a CI running several
  packages: it runs `tool/dev_build_cleanup.dart` when found, then deletes the `build/` folder they created (an existing
  one is kept). `--no-cleanup` (`PackageRunCiOptions.noCleanup`) skips both
* `run_ci --no-web-build` (`PackageRunCiOptions.noWebBuild`): no `flutter build web` nor `webdev build` (and no webdev
  activation), the other builds run, i.e. `--build --no-web-build` on windows and macos when the web build is done on
  linux. `--web-build` (`webBuildOnly`) only runs the web build. `--build` runs all the builds available, only the web
  one for now
* The `dart pub global` lock (concurrent activations) is a `GlobalLock` of synchronized 3.6.0, its lock file taken over
  10 seconds after its holder died (heartbeat), instead of a temp lock file only considered stale 5 minutes after a crash
* Requires synchronized 3.6.0
* `run_ci` cleanup also deletes the `.dart_tool/flutter_build/` folder the tests and the build created (flutter build
  cache): deleting `build/` alone made the next `flutter build` of the same app fail (`build/native_assets/<platform>`
  not found), i.e. a package building another one's app on CI

## 1.2.0

* Menus can be driven by an LLM agent (`package:dev_build/menu/menu_agent.dart`): the `menu` (state and output) and
  `menu_line` (a line typed by a user, prompts answered by the next line) commands, over the VM service extensions
  `ext.tekartik.agent.commands` and `ext.tekartik.agent.run` (the ones of tekartik_app_agent, so its `app-agent` MCP
  server connects to a menu), registered by the io console
* io console `--agent`: starts the VM service, prints its uri and keeps running once stdin is closed (a background run);
  agent lines are echoed as if typed
* `MenuLineProcessor`, an optional presenter interface (implemented by the io console); `MenuManager.runningCount` and
  `MenuManager.lastRunFailed`
* `run_ci --build`: when `webdev build` refuses a `build/` folder with other contents (no `.build.manifest`, such as the
  output of `webdev build -o web:build/web`), the folder is deleted and the build run again, once

## 1.1.17+3

* `run_ci --no-fatal-warnings`: analyze fails on errors only, the warnings and the infos are reported (for the analyze
  on the lowest versions, after `--pub-downgrade`); `PackageRunCiOptions.noFatalWarnings`
* `run_ci --no-vm-test` (and `--chrome-js-test`) no longer runs `flutter test` in a flutter package (it is the host
  test)
* `run_ci` skips the tests of a package whose `test` folder has no `_test.dart` file (`flutter test` failed on an
  empty folder left by git)
* Add `getPubGlobalInstalledPackages` and `checkAndPubGlobalActivatePackage` (`force` option), preferred names for
  `getInstalledGlobalPackages` and `checkAndActivatePackage` (kept); concurrent calls share a single
  `dart pub global list`
* Add `getDartInstalledPackages` (`all` and `force` options) and `DartInstalledCliPackage`, the `dart installed` lines
  parser (hosted, git, path, not active)

## 1.1.16

* `run_ci` runs `tool/dev_build_setup.dart` when found, after format and analyze, before the tests and the build
  (i.e. to build a web worker script); its errors are reported and ignored

## 1.1.15

* Console menu: an error thrown by a `command()` handler is reported on stderr (it was silently ignored), the menu
  keeps running
* Console menu: the `-h` example uses the exit command (`dart test_menu.dart 0 .`), `-` was rejected

## 1.1.14

* `run_ci --chrome-js-test` only runs chrome dart2js tests (it also ran vm and dart2wasm tests)
* `run_ci` skips node tests when node is not installed (`--no-node-test` and `--vm-test` were ignored for node then)
* `packageRunCi` uses `options.poolSize` when `poolSize` is not set
* `run_ci --dry-run` no longer runs `npm install` nor activates webdev, it displays them

## 1.1.13

* `run_ci` ignores `dart test` exit code 79 (no tests ran) for a platform, i.e. no chrome test when all tests are
  `@TestOn('vm')`

## 1.1.12

* `checkAndActivateWebdev`, `checkAndActivatePackage` and `deactivatePackage` hold a lock file shared by isolates and
  processes (concurrent `dart pub global activate` of the same package fail with exit code 66)

## 1.1.11

* `run_ci --recursive` (and `packageRunCi`) reads `dev_build_run_ci_config.yaml` files to `include`/`exclude` folders
* Add `checkAndInstallCliWebdev`, `checkAndInstallCliPackage` and `uninstallCliPackage` using `dart install`
  (preferred over `checkAndActivateWebdev` and `checkAndActivatePackage` using `dart pub global activate`)

## 1.1.10

* Don't look for projects inside the `test` folder of a project (`run_ci --recursive`, `packageRunCi`, `recursivePubPath`, `iteratePubPath`)

## 1.1.9

* Add `dev-build-menu`, `dev-build-package` and `dev-build-run-ci` agent skills in `skills/`, installable with `dart run skills@ get`

## 1.1.9-3

* Skip `flutter build web` when `lib/main.dart` is missing

## 1.1.9-2

* Add `iteratePubPath` and `IteratePubPathOptions`
* Add `PubIoPackage.format` and `PubIoPackage.checkFormat`

## 1.1.8+3

* Requires dart 3.12
* Add `isPubPackageRootSync`, `isPubPackageRoot`, `getPubPackageRoot`, `getPubPackageRootSync`
  to `build_support`
* Use pub workspace cache by default
* Add `SinglePackageCiRunner.runTest`

## 1.1.7+5

* Add `PubGlobalPackage` and related services for installing pub global package.
* Fix relative link handling when listing pub directories
* menu: add `writeln`

## 1.1.6

* menu: add `enterItem`/`leaveItem`

## 1.1.5+3

* Retry dart chrome test once on macos if timeout to connect

## 1.1.5

* reformat code when doing `--fix` option in `run_ci`

## 1.1.4

* Requires dart 3.10

## 1.1.3+1

* Add pubspecYamlGetDependenciesMap and copyWith method to VersionBoundaries
* Add pubspecYamlGetVersionOrNull helper

## 1.1.2+11

* Requires dart 3.7
* Add `chrome-js-test` and `vm-test` options to run_ci to run only tests.
* Add `compiledExe` helper to dart package
* Add get dependency helper to DartPackageReader
* Handle workspace in `run_ci` when mixin dart and flutter projects
* Add `popMenu` helper to `menu.dart`'
* Skip project starting with underscore in `run_ci` (i.e. `_` also)

## 1.1.1+8

* Add `pathGetResolvedPackagePath`, `pathGetPubspecOverridesYamlPath`, `pathGetResolvedWorkPath`,
  `pathGetPackageConfigJsonPath`, `pathGetResolvedPackagePath`, `pathGetResolvedWorkPath`  helpers
  to `build_support`
* Add `runCiInitPubWorkspacesCache` to `package`
* Adding basic interactive menu in run_ci
* Start handling workspace

## 1.1.0+3

* Split dart test runner per platform

## 1.1.0+2

* menu: Make prompt not nullable (kind of breaking change, sorry...)
* allow reading config (package_config.json) when finding sub-projects

## 1.0.1

* Export `process_run/shell.dart` in `shell.dart`

## 1.0.0+14

* Make it `1.0.0`
* Add `PubDependencyKind` and `pubspecYamlGetDependenciesPackageName` helper

## 0.16.7+4

* test using node if supported.

## 0.16.6

* test using dart2wasm if supported.

## 0.16.5

* Simple io menu

## 0.16.4+3

* Fix recursive pub path concurrency

## 0.16.3+2

* Initial version from  `dev_test`
* Fix remove dependency