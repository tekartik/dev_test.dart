## 1.0.5+1

* Documentation: `setUp` / `tearDown` dartdocs, `skip_test` and `solo_test` ignore their parameter, the limits
  of the console menu (README, doc, skill)

## 1.0.5

* `mainDevTestMenu`: the `setUp`/`tearDown` of the parent groups also run around the tests of a nested group, in
  the `package:test` order (tearDowns inner first and in reverse order, even after a failure)
* Documentation: README getting started (the test dependency), platforms, the console menu and its limits, common
  mistakes; doc/ and example/main_menu.dart (passes the arguments) up to date; skill updated
* Requires `dev_build` 1.2.2

## 1.0.4

* Add `dev-test-testing` agent skill in `skills/`, installable with `dart run skills@ get`

## 1.0.3

* Requires dart 3.12

## 1.0.2

* add `mainDevTestMenu` to run tests in a menu

## 1.0.1+1

* Requires dart 3.11

## 1.0.1

* Requires dart 3.7

## 1.0.0+5

* Remove `test` dependency, use `test_core` directly.

## 0.16.4

* Split build feature into a separate package `dev_build`

## 0.16.3

* Add `--fix` option to `run_ci` to perform `dart fix --apply` recursively.

## 0.16.2+3

* Add `DartPackage` and `DartPackageIo` helpers
* Add `--pub-downgrade` option to `run_ci`

## 0.16.1+4

* dart 3 support
* Add `--ignore-sdk-constraints`, `--min-sdk` and `--max-sdk` options to `run_ci`

## 0.15.7+3

* Add `--ignore-errors` options to `run_ci`
* Use `dart format` instead of `flutter format` deprecated in dart 2.19

## 0.15.6

* strict-casts and strict-inference support

## 0.15.5+2

* Use `dart format` instead of `dart_style:format`
* Requires sdk 2.18

## 0.15.4+4

* add flag `prj-info` (extra project information) to `run_ci` executable 
* add flag `no-run-ci` (no action) to `run_ci` executable
 
## 0.15.3+1

* recursivePubPath now check whether dart version is supported
* dart 2.14 lints

## 0.15.2+2

* Add `dry-run` options to `run_ci`.

## 0.15.1

* `nnbd` supports, breaking change.

## 0.13.5

* Add `build_support.dart` to help building project for testing.
* Allow running on NNBD projects

## 0.13.3+12

* Add `packageRunCi` to run common dart/flutter package test, node test and nnbd tests.
* Skipped `dart pub run build_runner test -- -p chrome` on travis for ioPackageRunCi
* Add `run_ci` executable, usable with `dart pub global run dev_test:run_ci`

## 0.13.1+1

* remove meta code allow code sharing with flutter

## 0.12.0

* dart2 only

## 0.11.0

* `implicit-casts: false` support

## 0.10.0

* bug fix
* dart 2.0.0 support

## 0.6.0

* Add for multiple `setUp()`, `tearDown()`, `setUpAll()` and `tearDownAll()` in the same group
* Travis test integration

## 0.5.0

* Add support for `setUpAll()` and `tearDownAll()` methods

## 0.4.0

* Initial revision with `solo_test`, `solo_group`, `skip_test` and `skip_group` support 