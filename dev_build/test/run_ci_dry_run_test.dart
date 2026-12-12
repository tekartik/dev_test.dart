@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:dev_build/src/node_support.dart';
import 'package:path/path.dart';
import 'package:process_run/shell.dart';
import 'package:test/test.dart';

var _topDir = join('.dart_tool', 'dev_build', 'test', 'run_ci_dry_run');

/// Create a package named [name] with a test folder.
Future<String> _createPackage(
  String name, {
  List<String> devDependencies = const [],
  String? dartTestYaml,
  Map<String, String> files = const {},
}) async {
  var path = join(_topDir, name);
  await Directory(path).create(recursive: true);
  await File(join(path, 'pubspec.yaml')).writeAsString('''
name: $name
environment:
  sdk: ^3.12.0
dev_dependencies:
  test: any
${devDependencies.map((dependency) => '  $dependency: any').join('\n')}
''');
  await File(join(path, 'test', 'a_test.dart')).create(recursive: true);
  if (dartTestYaml != null) {
    await File(join(path, 'dart_test.yaml')).writeAsString(dartTestYaml);
  }
  for (var entry in files.entries) {
    await File(
      join(path, entry.key),
    ).create(recursive: true).then((file) => file.writeAsString(entry.value));
  }
  return path;
}

/// Run `run_ci` in dry run mode on [path], returning the printed lines,
/// without its pub get step unless [pubGet] is true.
Future<String> _runCiDryRun(
  String path,
  String args, {
  Map<String, String>? environment,
  bool pubGet = false,
}) async {
  var results =
      await Shell(
        verbose: false,
        environment: environment,
        includeParentEnvironment: environment == null,
      ).run(
        '${shellArgument(Platform.resolvedExecutable)} run'
        ' ${shellArgument(join('bin', 'run_ci.dart'))}'
        ' --dry-run${pubGet ? '' : ' --no-pub-get'} --no-recursive $args'
        ' ${shellArgument(path)}',
      );
  return results.first.outText;
}

/// The `dart test` lines of [out].
List<String> _dartTestLines(String out) => LineSplitter.split(
  out,
).where((line) => line.startsWith(r'$ dart test')).toList();

void main() {
  var timeout = const Timeout(Duration(minutes: 2));
  group('run_ci dry run', () {
    test(
      'flutter test is the vm test',
      () async {
        var path = join(_topDir, 'flutter_app');
        // Recreated: the test files change below.
        if (Directory(path).existsSync()) {
          await Directory(path).delete(recursive: true);
        }
        await Directory(path).create(recursive: true);
        await File(join(path, 'pubspec.yaml')).writeAsString('''
name: flutter_app
environment:
  sdk: ^3.12.0
dependencies:
  flutter:
    sdk: flutter
''');
        await File(join(path, 'lib', 'main.dart')).create(recursive: true);
        await File(join(path, 'test', 'a_test.dart')).create(recursive: true);
        List<String> flutterLines(String out) => LineSplitter.split(
          out,
        ).where((line) => line.startsWith(r'$ flutter')).toList();
        // flutter test is the host (vm) test.
        expect(flutterLines(await _runCiDryRun(path, '--vm-test')), [
          r'$ flutter test --no-pub',
        ]);
        expect(
          flutterLines(await _runCiDryRun(path, '--test --no-vm-test')),
          isEmpty,
        );
        expect(
          flutterLines(await _runCiDryRun(path, '--chrome-js-test')),
          isEmpty,
        );
        expect(flutterLines(await _runCiDryRun(path, '--analyze')), [
          r'$ flutter analyze --no-pub .',
        ]);
        // Errors only.
        expect(
          flutterLines(
            await _runCiDryRun(path, '--analyze --no-fatal-warnings'),
          ),
          [r'$ flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings .'],
        );
        // The web build (the only build for now).
        await File(join(path, 'web', 'index.html')).create(recursive: true);
        for (var args in ['--build', '--web-build']) {
          expect(flutterLines(await _runCiDryRun(path, args)), [
            r'$ flutter build web --no-pub',
          ], reason: args);
        }
        expect(
          flutterLines(await _runCiDryRun(path, '--build --no-web-build')),
          isEmpty,
        );
        // A test folder without any _test.dart file: no flutter test.
        await File(join(path, 'test', 'a_test.dart')).delete();
        await File(
          join(path, 'test', 'src', 'helper.dart'),
        ).create(recursive: true);
        expect(flutterLines(await _runCiDryRun(path, '--vm-test')), isEmpty);
        // In a sub folder, it counts.
        await File(
          join(path, 'test', 'src', 'b_test.dart'),
        ).create(recursive: true);
        expect(flutterLines(await _runCiDryRun(path, '--vm-test')), [
          r'$ flutter test --no-pub',
        ]);
      },
      timeout: timeout,
      // run_ci skips the flutter packages without flutter.
      skip: !isFlutterSupportedSync ? 'flutter not supported' : false,
    );

    test('chrome-js-test', () async {
      var path = await _createPackage(
        'chrome_js',
        devDependencies: ['build_web_compilers'],
      );
      // Only chrome, no vm.
      expect(_dartTestLines(await _runCiDryRun(path, '--chrome-js-test')), [
        r'$ dart test --platform chrome',
      ]);
    }, timeout: timeout);

    test('no vm test, no other platform', () async {
      // Neither web nor node, no dart_test.yaml: nothing left to run (not
      // the vm tests).
      var path = await _createPackage('no_vm_test');
      expect(
        _dartTestLines(await _runCiDryRun(path, '--test --no-vm-test')),
        isEmpty,
      );
      expect(
        _dartTestLines(await _runCiDryRun(path, '--chrome-js-test')),
        isEmpty,
      );
      expect(_dartTestLines(await _runCiDryRun(path, '--test')), [
        r'$ dart test --platform vm',
      ]);
    }, timeout: timeout);

    test('sdk filter in recursive mode', () async {
      var root = join(_topDir, 'sdk_filter');
      var oldSdkPath = join(root, 'old_sdk');
      await Directory(oldSdkPath).create(recursive: true);
      await File(join(oldSdkPath, 'pubspec.yaml')).writeAsString('''
name: old_sdk
environment:
  sdk: '>=2.0.0 <3.0.0'
''');
      await _createPackage(join('sdk_filter', 'new_sdk'));

      /// The package paths printed by a recursive run (the default).
      Future<String> printPaths(String args) async =>
          (await Shell(verbose: false).run(
            '${shellArgument(Platform.resolvedExecutable)} run'
            ' ${shellArgument(join('bin', 'run_ci.dart'))}'
            ' --print-path $args ${shellArgument(root)}',
          )).outText;

      var out = await printPaths('');
      expect(out, contains('new_sdk'));
      expect(out, isNot(contains('old_sdk')));
      expect(
        await printPaths('--ignore-sdk-constraints'),
        allOf(contains('new_sdk'), contains('old_sdk')),
      );
      out = await printPaths('--min-sdk ${shellArgument('>=3.13.0')}');
      expect(out, isNot(contains('new_sdk')));
      expect(out, isNot(contains('old_sdk')));
      expect(
        await printPaths('--max-sdk ${shellArgument('<=3.0.0')}'),
        allOf(contains('old_sdk'), isNot(contains('new_sdk'))),
      );
    }, timeout: timeout);

    test('chrome-js-test dart2js only', () async {
      var path = await _createPackage(
        'chrome_js_compilers',
        devDependencies: ['build_web_compilers'],
        dartTestYaml: '''
platforms:
  - vm
  - chrome
compilers:
  - dart2js
  - dart2wasm
''',
      );
      expect(_dartTestLines(await _runCiDryRun(path, '--chrome-js-test')), [
        r'$ dart test --platform chrome --compiler dart2js',
      ]);
    }, timeout: timeout);

    test('dev_build_setup', () async {
      var path = await _createPackage(
        'dev_build_setup',
        files: {'tool/dev_build_setup.dart': 'void main() {}'},
      );
      var lines = LineSplitter.split(
        await _runCiDryRun(path, ''),
      ).where((line) => line.startsWith(r'$ ')).toList();
      // tool\dev_build_setup.dart on windows.
      var setupLine = '\$ dart run ${join('tool', 'dev_build_setup.dart')}';
      var setupIndex = lines.indexOf(setupLine);
      expect(setupIndex, isNot(-1));
      // After analyze, before the tests.
      expect(
        lines.indexWhere((line) => line.startsWith(r'$ dart analyze')),
        lessThan(setupIndex),
      );
      expect(
        lines.indexWhere((line) => line.startsWith(r'$ dart test')),
        greaterThan(setupIndex),
      );
      // Not for analyze only.
      expect(await _runCiDryRun(path, '--analyze'), isNot(contains(setupLine)));
    }, timeout: timeout);

    test('cleanup', () async {
      var path = await _createPackage(
        'dev_build_cleanup',
        files: {'tool/dev_build_cleanup.dart': 'void main() {}'},
      );
      var buildDir = Directory(join(path, 'build'));
      if (buildDir.existsSync()) {
        await buildDir.delete(recursive: true);
      }
      // tool\dev_build_cleanup.dart on windows.
      var cleanupLine = '\$ dart run ${join('tool', 'dev_build_cleanup.dart')}';
      var deleteLine = '# Delete build/ if created';
      var deleteFlutterBuildLine =
          '# Delete .dart_tool/flutter_build/ if created';
      var lines = LineSplitter.split(await _runCiDryRun(path, '')).toList();
      var cleanupIndex = lines.indexOf(cleanupLine);
      expect(cleanupIndex, isNot(-1));
      // After the tests, then the build/ folder.
      expect(
        lines.lastIndexWhere((line) => line.startsWith(r'$ dart test')),
        lessThan(cleanupIndex),
      );
      expect(lines.indexOf(deleteLine), greaterThan(cleanupIndex));
      expect(
        lines.indexOf(deleteFlutterBuildLine),
        greaterThan(lines.indexOf(deleteLine)),
      );
      // Not for analyze only nor with --no-cleanup.
      for (var args in ['--analyze', '--no-cleanup']) {
        var out = await _runCiDryRun(path, args);
        expect(out, isNot(contains(cleanupLine)), reason: args);
        expect(out, isNot(contains(deleteLine)), reason: args);
        expect(out, isNot(contains(deleteFlutterBuildLine)), reason: args);
      }
      // An existing build/ folder is kept.
      await buildDir.create();
      try {
        var out = await _runCiDryRun(path, '');
        expect(out, contains(cleanupLine));
        expect(out, isNot(contains(deleteLine)));
      } finally {
        await buildDir.delete(recursive: true);
      }
    }, timeout: timeout);

    test('webdev build', () async {
      var path = await _createPackage(
        'webdev_build',
        devDependencies: ['build_runner', 'build_web_compilers'],
        files: {'web/index.html': '<!DOCTYPE html>'},
      );
      List<String> webdevLines(String out) => LineSplitter.split(
        out,
      ).where((line) => line.contains('webdev build')).toList();
      // webdev never runs `dart pub deps`: after run_ci's own pub get...
      expect(webdevLines(await _runCiDryRun(path, '--build', pubGet: true)), [
        r'$ dart pub global run webdev build --offline',
      ]);
      // ...and with --no-pub-get (the build job of the shared CI workflows).
      expect(webdevLines(await _runCiDryRun(path, '--build')), [
        r'$ dart pub global run webdev build --offline',
      ]);
    }, timeout: timeout);

    test('no-fatal-warnings', () async {
      var path = await _createPackage('no_fatal_warnings');
      List<String> analyzeLines(String out) => LineSplitter.split(
        out,
      ).where((line) => line.startsWith(r'$ dart analyze')).toList();
      expect(analyzeLines(await _runCiDryRun(path, '--analyze')), [
        r'$ dart analyze --fatal-warnings --fatal-infos .',
      ]);
      // Errors only.
      expect(
        analyzeLines(await _runCiDryRun(path, '--analyze --no-fatal-warnings')),
        [r'$ dart analyze --no-fatal-warnings .'],
      );
    }, timeout: timeout);

    group('node', () {
      late String path;
      setUpAll(() async {
        path = await _createPackage(
          'node_platform',
          dartTestYaml: '''
platforms:
  - vm
  - node
''',
        );
      });

      test('no-node-test', () async {
        expect(_dartTestLines(await _runCiDryRun(path, '--no-node-test')), [
          r'$ dart test --platform vm',
        ]);
      }, timeout: timeout);

      test('node not installed', () async {
        // Only the dart executable in the path and no user env paths.
        var userEnvFile = File(join(_topDir, 'empty_user_env.yaml'));
        await userEnvFile.writeAsString('');
        var environment = <String, String>{
          for (var key in ['HOME', 'PUB_CACHE', 'USERPROFILE', 'APPDATA'])
            if (Platform.environment[key] != null)
              key: Platform.environment[key]!,
          'PATH': dirname(Platform.resolvedExecutable),
          'TEKARTIK_PROCESS_RUN_USER_ENV_FILE_PATH': userEnvFile.absolute.path,
        };
        expect(
          _dartTestLines(
            await _runCiDryRun(path, '--test', environment: environment),
          ),
          [r'$ dart test --platform vm'],
        );
      }, timeout: timeout);
    });

    test('no npm install', () async {
      var path = await _createPackage(
        'npm_install',
        devDependencies: ['build_node_compilers'],
        files: {'package.json': '{}'},
      );
      var out = await _runCiDryRun(path, '--test');
      if (isNpmSupported && isNodeSupportedSync) {
        expect(out, contains(r'$ npm install'));
      }
      // Nothing installed.
      expect(Directory(join(path, 'node_modules')).existsSync(), isFalse);
      expect(File(join(path, 'package-lock.json')).existsSync(), isFalse);
    }, timeout: timeout);

    test('--no-npm-install with node in dart_test.yaml', () async {
      var path = await _createPackage(
        'no_npm_install_dart_test_node',
        dartTestYaml: '''
platforms:
  - vm
  - node
''',
        files: {'package.json': '{}'},
      );
      var out = await _runCiDryRun(path, '--test --no-npm-install');
      expect(out, isNot(contains(r'$ npm install')));
      if (isNpmSupported && isNodeSupportedSync) {
        // Without the flag, npm install runs.
        out = await _runCiDryRun(path, '--test');
        expect(out, contains(r'$ npm install'));
      }
    }, timeout: timeout);

    test('no webdev activation', () async {
      var path = await _createPackage(
        'webdev_build',
        devDependencies: ['build_runner', 'build_web_compilers'],
        files: {join('web', 'index.html'): '<html></html>'},
      );
      var out = await _runCiDryRun(path, '--build');
      // Displayed, not run.
      expect(out, contains('# Activate webdev if needed'));
      expect(out, contains(r'$ dart pub global activate webdev'));
      expect(out, contains(r'$ dart pub global run webdev build'));
      // Web build only, same for now.
      out = await _runCiDryRun(path, '--web-build');
      expect(out, contains(r'$ dart pub global run webdev build'));
      expect(out, isNot(contains(r'$ dart test')));
      // No web build: no webdev activation either.
      out = await _runCiDryRun(path, '--build --no-web-build');
      expect(out, isNot(contains('# Activate webdev')));
      expect(out, isNot(contains(r'$ dart pub global')));
    }, timeout: timeout);

    group('skip flutter', () {
      var root = join(_topDir, 'skip_flutter');
      const analyzeLine = r'$ dart analyze --fatal-warnings --fatal-infos .';
      const flutterDependency = '''
dependencies:
  flutter:
    sdk: flutter
''';

      /// Create the package [dir] (posix, relative to [root]) with a test.
      Future<void> createPackage(String dir, [String pubspecExtra = '']) async {
        var path = joinAll([root, ...dir.split('/')]);
        await Directory(path).create(recursive: true);
        await File(join(path, 'pubspec.yaml')).writeAsString('''
name: ${dir.split('/').last}
environment:
  sdk: ^3.12.0
$pubspecExtra''');
        await File(join(path, 'test', 'a_test.dart')).create(recursive: true);
      }

      setUpAll(() async {
        await createPackage('dart_package');
        await createPackage('flutter_app', flutterDependency);
        // A dart package (dart analyze, dart test) whose pub get needs
        // flutter.
        await createPackage('flutter_sdk_only', '''
dev_dependencies:
  flutter_test:
    sdk: flutter
''');
        await createPackage('ws_dart', '''
workspace:
  - dart_b
''');
        await createPackage('ws_dart/dart_b', 'resolution: workspace\n');
        await createPackage('ws_mixed', '''
workspace:
  - app_flutter
  - dart_a
''');
        await createPackage('ws_mixed/dart_a', 'resolution: workspace\n');
        await createPackage(
          'ws_mixed/app_flutter',
          'resolution: workspace\n$flutterDependency',
        );
      });

      /// A recursive `run_ci [args]` on [root].
      Future<ProcessResult> runCi(String args) async =>
          (await Shell(verbose: false).run(
            '${shellArgument(Platform.resolvedExecutable)} run'
            ' ${shellArgument(join('bin', 'run_ci.dart'))}'
            ' $args ${shellArgument(root)}',
          )).first;

      /// The lines printed for each package (its posix path relative to
      /// [root]) by a recursive dry run, comments excluded.
      Map<String, List<String>> packagesLines(String out) {
        var map = <String, List<String>>{};
        List<String>? lines;
        for (var line in LineSplitter.split(out)) {
          const header = '# package: ';
          if (line.startsWith(header)) {
            var dir = relative(line.substring(header.length), from: root);
            lines = map[split(dir).join('/')] = <String>[];
          } else if (!line.startsWith('# ') && line.trim().isNotEmpty) {
            lines!.add(line);
          }
        }
        return map;
      }

      /// The dart only packages, run with dart only.
      void expectDartPackagesLines(Map<String, List<String>> lines) {
        expect(lines['dart_package'], [r'$ dart pub get', analyzeLine]);
        // A single pub get for the workspace.
        expect(lines['ws_dart'], [r'$ dart pub get']);
        expect(lines['ws_dart/dart_b'], [analyzeLine]);
      }

      const flutterPackages = [
        'flutter_app',
        'flutter_sdk_only',
        'ws_mixed/app_flutter',
      ];
      // The packages of a workspace with a flutter package, its root included.
      const flutterWorkspacePackages = ['ws_mixed', 'ws_mixed/dart_a'];
      const allPackages = [
        'dart_package',
        ...flutterPackages,
        'ws_dart',
        'ws_dart/dart_b',
        ...flutterWorkspacePackages,
      ];

      test('--skip-flutter', () async {
        var lines = packagesLines(
          (await runCi('--dry-run --analyze --skip-flutter')).outText,
        );
        expect(lines.keys, unorderedEquals(allPackages));
        expectDartPackagesLines(lines);
        for (var package in flutterPackages) {
          expect(lines[package], [
            'Skipping (--skip-flutter): flutter package',
          ], reason: package);
        }
        for (var package in flutterWorkspacePackages) {
          expect(lines[package], [
            allOf(
              startsWith(
                'Skipping (--skip-flutter): pub workspace with a flutter'
                ' package, ',
              ),
              endsWith('app_flutter'),
            ),
          ], reason: package);
        }
        // Nothing runs flutter.
        expect(
          lines.values.expand((lines) => lines),
          everyElement(isNot(contains('flutter pub'))),
        );
      }, timeout: timeout);

      test('--skip-flutter --print-path', () async {
        /// The packages listed, posix paths relative to [root].
        Future<List<String>> printPaths(String args) async =>
            LineSplitter.split((await runCi('--print-path $args')).outText)
                .map((path) => split(relative(path, from: root)).join('/'))
                .toList();

        expect(await printPaths(''), unorderedEquals(allPackages));
        // Skipped packages are not listed.
        expect(
          await printPaths('--skip-flutter'),
          unorderedEquals(['dart_package', 'ws_dart', 'ws_dart/dart_b']),
        );
      }, timeout: timeout);

      test(
        'flutter installed',
        () async {
          var lines = packagesLines(
            (await runCi('--dry-run --analyze')).outText,
          );
          expect(lines.keys, unorderedEquals(allPackages));
          expectDartPackagesLines(lines);
          expect(lines['flutter_app'], [
            r'$ flutter pub get',
            r'$ flutter analyze --no-pub .',
          ]);
          expect(lines['flutter_sdk_only'], [
            r'$ flutter pub get',
            analyzeLine,
          ]);
          // A single flutter pub get for the workspace.
          expect(lines['ws_mixed'], [r'$ flutter pub get']);
          expect(lines['ws_mixed/app_flutter'], [
            r'$ flutter analyze --no-pub .',
          ]);
          expect(lines['ws_mixed/dart_a'], [analyzeLine]);
        },
        timeout: timeout,
        skip: !isFlutterSupportedSync ? 'flutter not supported' : false,
      );

      test(
        'flutter not installed',
        () async {
          // No failure, as with --skip-flutter (a dart only CI).
          var result = await runCi('--dry-run --analyze');
          var lines = packagesLines(result.outText);
          expect(lines.keys, unorderedEquals(allPackages));
          expectDartPackagesLines(lines);
          for (var package in [
            ...flutterPackages,
            ...flutterWorkspacePackages,
          ]) {
            expect(lines[package], isEmpty, reason: package);
          }
          var errLines = LineSplitter.split(result.errText).toList();
          expect(
            errLines
                .where(
                  (line) =>
                      line.startsWith('flutter not supported for package in '),
                )
                .length,
            flutterPackages.length + flutterWorkspacePackages.length,
          );
          expect(
            errLines
                .where(
                  (line) =>
                      line.contains('(pub workspace with a flutter package, '),
                )
                .length,
            flutterWorkspacePackages.length,
          );
        },
        timeout: timeout,
        skip: isFlutterSupportedSync ? 'flutter installed' : false,
      );
    });
  });
}
