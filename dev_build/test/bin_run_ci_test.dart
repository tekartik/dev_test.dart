@TestOn('vm')
library;

import 'dart:io';

import 'package:dev_build/package.dart';
// ignore: unused_import
import 'package:dev_build/src/dev_utils.dart';
import 'package:dev_build/src/version.dart';
import 'package:path/path.dart';
import 'package:process_run/shell_run.dart';
import 'package:test/test.dart';

var rootProjectPath = '..';

class _RunCiBinContext {
  _RunCiBinContext(this.shell);
  final Shell shell;
}

var compiledRunCiExeFuture = DartPackageIo('.').compiledExe(
  script: join('bin', 'run_ci.dart'),
  minVersion: packageVersion,
  verbose: false, // devWarning(true),
);

void main() {
  group('bin', () {
    group('run_ci', () {
      Future<_RunCiBinContext> setupDartScriptShell() async {
        return _RunCiBinContext(
          Shell(
            environment: ShellEnvironment()
              ..aliases['run_ci'] = 'dart run ${join('bin', 'run_ci.dart')}',
          ),
        );
      }

      Future<_RunCiBinContext> setupCompiledScriptShell() async {
        var compiledRunCiExe = await compiledRunCiExeFuture;
        return _RunCiBinContext(
          Shell(
            environment: ShellEnvironment()
              ..aliases['run_ci'] = compiledRunCiExe.path,
          ),
        );
      }

      void runCiGroup(
        String name,
        Future<_RunCiBinContext> Function() runCiSetupAll,
      ) {
        late _RunCiBinContext context;
        late Shell shell;
        setUpAll(() async {
          context = await runCiSetupAll();
          shell = context.shell;
        });
        group(name, () {
          test('root_no_action', () async {
            await shell.run(
              'run_ci --print-path --no-vm-test --no-browser-test --no-node-test'
              ' --no-format --no-analyze'
              ' $rootProjectPath',
            );
          });
          test('root_no_package', () async {
            try {
              // Should fail for dev_test
              await shell.run('run_ci --offline --pub-get --no-override ..');
            } on ShellException catch (e) {
              /// Github actions return 255...
              expect(e.result!.exitCode, anyOf(1, 255));
            }

            // No offline needed for dev_test!
            await shell.run('run_ci --pub-get --no-override ..');

            try {
              await shell.run('run_ci --offline --pub-get .. --no-recursive');
              fail('should fail');
            } on ShellException catch (e) {
              expect(e.result!.exitCode, 1);
            }
          });
          test('root_info', () async {
            await shell.run('run_ci --no-run-ci --prj-info $rootProjectPath');
          });
        });
      }

      runCiGroup('run_ci.dart', setupDartScriptShell);
      runCiGroup('run_ci.exe', setupCompiledScriptShell);

      test('config --skip-run-ci <path> marks <path>', () async {
        // Run from a scratch folder: a wrong folder marked is never this
        // package.
        var tempDir = await Directory.systemTemp.createTemp('run_ci_config');
        try {
          var cwd = Directory(join(tempDir.path, 'cwd'))..createSync();
          var target = Directory(join(tempDir.path, 'pkg'))..createSync();
          var shell = Shell(workingDirectory: cwd.path, verbose: false);
          var packageConfig = absolute(
            join('.dart_tool', 'package_config.json'),
          );
          await shell.run(
            'dart --packages=${shellArgument(packageConfig)}'
            ' ${shellArgument(absolute(join('bin', 'run_ci.dart')))}'
            ' config --skip-run-ci ${shellArgument(target.path)}',
          );
          expect(
            File(join(target.path, '.local', '.skip_run_ci')).existsSync(),
            isTrue,
          );
          expect(
            File(join(cwd.path, '.local', '.skip_run_ci')).existsSync(),
            isFalse,
          );
        } finally {
          await tempDir.delete(recursive: true);
        }
      });
      // Several pub get of the 4 packages in a test, over the default 30s
      // on a slow machine.
    }, timeout: const Timeout(Duration(minutes: 5)));
  });
}
