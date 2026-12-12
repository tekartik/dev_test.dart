# run_ci executable reference

`run_ci [<path>...] [<flags>]` (`bin/run_ci.dart`), invoked as:

* `dart run dev_build:run_ci` in a package depending on `dev_build`.
* `dart run dev_build:run_ci@` from pub.dev, without dependency nor install.
* `run_ci` once installed with `dart install dev_build` (compiled), or with
  the legacy `dart pub global activate dev_build` (also
  `dart pub global run dev_build:run_ci`).

Without a path the current directory is used. Several paths can be given.

## Flags

| Flag | `PackageRunCiOptions` | Effect |
|---|---|---|
| `--version` | | print the dev_build version |
| `-v`, `--verbose` | `verbose` | verbose output |
| `--no-pub-get` | `noPubGet` | skip `pub get` |
| `--no-format` | `noFormat` | skip the format check |
| `--no-analyze` | `noAnalyze` | skip analyze |
| `--no-fatal-warnings` | `noFatalWarnings` | analyze fails on errors only, warnings and infos are reported (i.e. after a `--pub-downgrade`) |
| `--no-test` | `noTest` | skip tests |
| `--no-build` | `noBuild` | skip the builds |
| `--no-web-build` | `noWebBuild` | skip the web build (`flutter build web`, `webdev build` and its activation), the other builds run |
| `--no-cleanup` | `noCleanup` | after the tests and the build, do not run `tool/dev_build_cleanup.dart` nor delete the `build/` and `.dart_tool/flutter_build/` folders they created |
| `--pub-get` | `pubGetOnly` | only `pub get` |
| `--pub-upgrade` | `pubUpgradeOnly` | only `pub upgrade` |
| `--pub-downgrade` | `pubDowngradeOnly` | only `pub downgrade` |
| `--format` | `formatOnly` | only the format check |
| `--analyze` | `analyzeOnly` | only analyze |
| `--test` | `testOnly` | only tests |
| `--build` | `buildOnly` | only the builds (all the available ones, only web for now) |
| `--web-build` | `webBuildOnly` | only the web build |
| `--fix` | `fixOnly` | `dart format` then `dart fix --apply` |
| `--vm-test` | `vmTestOnly` | tests on the VM only |
| `--no-vm-test` | `noVmTest` | no VM tests (nothing for a Dart package without web nor node support) |
| `--no-browser-test` | `noBrowserTest` | no chrome tests |
| `--chrome-js-test` | `chromeJsTestOnly` | chrome with dart2js only |
| `--no-node-test` | `noNodeTest` | no node tests |
| `--no-npm-install` | `noNpmInstall` | do not run `npm install` (node tests from the pubspec or `dart_test.yaml`) |
| `--offline` | `offline` | `pub get --offline` |
| `--no-override` | `noOverride` | ignore `tool/run_ci_override.dart` and `.local/.skip_run_ci` |
| `--skip-flutter` | `skipFlutter` | skip the packages that need flutter (a package depending on the flutter sdk, every package of a pub workspace holding one), only `dart` is run; they print `Skipping (--skip-flutter): ...` and are not listed by `--print-path` |
| `-i`, `--ignore-errors` | `ignoreErrors` | continue with the next package on failure |
| `--recursive` / `--no-recursive` | `recursive` | default on in the CLI |
| `-j`, `--concurrency <n>` | `poolSize` | packages run in parallel (default 1) |
| `--ignore-sdk-constraints` | `FilterDartProjectOptions(ignoreSdkConstraints: true)` | include packages whose sdk constraint does not match (listed by `--print-path`/`--prj-info`, not run) |
| `--min-sdk '<constraint>'` | `FilterDartProjectOptions(minSdk:)` | only packages whose `sdk` lower bound matches |
| `--max-sdk '<constraint>'` | `FilterDartProjectOptions(maxSdk:)` | only packages whose `sdk` upper bound matches |
| `--prj-info` | `prjInfo` | print absolute path, sdk constraint, `flutter` tag |
| `--no-run-ci` | `noRunCi` | stop after project info |
| `--print-path` | `printPath` | only print the package path |
| `--dry-run` | `dryRun` | print the commands, do not run them |
| `-h`, `--help` | | usage |

Sub commands:

* `run_ci config --skip-run-ci [<path>]` creates `<path>/.local/.skip_run_ci`.
* `run_ci menu` opens the interactive console menu (`runCiMenu`, see the
  `dev-build-menu` skill): info, pub get/upgrade/downgrade, dump
  dependencies, run_ci, analyze, format.

## Commands run per package

Dart package (`$dofPub` is `dart pub`, or `flutter pub` when the package
needs flutter: it, or a package of its pub workspace, root included, has the
`flutter` dependency, another `sdk: flutter` dependency or a `flutter`
constraint in `environment`; such a package is skipped with `--skip-flutter`
and when flutter is not installed):

```
$dofPub get [--offline]            # or upgrade / downgrade
dart format --set-exit-if-changed <dirs>
dart analyze --fatal-warnings --fatal-infos .
dart run tool/dev_build_setup.dart # when found, tests or build on
dart test --platform vm [<testOptions>]
dart test --platform chrome [--compiler dart2js --compiler dart2wasm]   # build_web_compilers
dart test --platform node --compiler dart2js                            # build_node_compilers
dart pub global run webdev build --offline   # build_web_compilers + build_runner + web/index.html (webdev 3.7.2+)
dart run tool/dev_build_cleanup.dart # when found, tests or build on, unless --no-cleanup
# then build/ and .dart_tool/flutter_build/ are deleted when created by the steps above, unless --no-cleanup
```

Flutter package:

```
flutter pub get [--offline]
dart format --set-exit-if-changed <dirs>
flutter analyze --no-pub .
dart run tool/dev_build_setup.dart # when found, tests or build on
flutter test --no-pub [<testOptions>]
flutter build web --no-pub         # web/index.html + lib/main.dart present
dart run tool/dev_build_cleanup.dart # when found, tests or build on, unless --no-cleanup
# then build/ and .dart_tool/flutter_build/ are deleted when created by the steps above, unless --no-cleanup
```

`--fix`:

```
dart format <dirs>
dart fix --apply
```

`<dirs>` are the top level folders of the package that contain at least one
`.dart` file, excluding hidden folders, `build`, `deploy`, `node_modules`,
`.dart_tool` and nested packages. `.` is used when none is found.

## Package selection in recursive mode

* A folder is a package when it has a `pubspec.yaml` with an
  `environment: sdk:` constraint matching the running `dart` (or the
  `--min-sdk`/`--max-sdk`/`--ignore-sdk-constraints` filter).
* Hidden folders, `build`, `deploy`, `node_modules` and the `test` folder
  of a package are not visited. Symbolic links are followed, except a link
  to a folder being scanned or above it.
* Packages named `_something` only get `pub get`.
* A pub workspace root gets a single `pub get`; its members are then run
  without repeating it.
* `.local/.skip_run_ci` skips the package (unless `--no-override`).
* `--skip-flutter` skips the packages that need flutter: a flutter package,
  a package with another dependency from the flutter sdk, and every package
  of a pub workspace holding one (root and dart members included, one
  resolution for the workspace). Without flutter installed they are skipped
  too (`flutter not supported for package in ...` on stderr), the run does
  not fail.
* `dev_build_run_ci_config.yaml` in any visited folder filters it and its
  sub folders: `include:` (only these sub folders, default all) then
  `exclude:` (not these, `.` for the folder itself), paths relative to the
  file. The files above the paths given on the command line are not read.
* A Flutter package is skipped with a message when `flutter` is not
  installed.
* On macOS a `Timed out waiting for Chrome to connect` failure is retried
  once.
