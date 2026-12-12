import 'package:args/args.dart';
import 'package:dev_build/menu/menu_io.dart';
import 'package:dev_build/package.dart';
import 'package:dev_build/shell.dart';
import 'package:dev_build/src/io/run_ci_menu.dart';
import 'package:dev_build/src/pub_io.dart';
import 'package:dev_build/src/run_ci.dart';
import 'package:dev_build/src/version.dart';
import 'package:path/path.dart';
import 'package:process_run/stdio.dart';

/// ci version
final version = packageVersion;

/// Print version.
void printVersion() {
  stdout.writeln(version);
}

/// prj info
var prjInfoFlagName = 'prj-info';

/// print path
var printPathFlagName = 'print-path';

/// no run ci
var noRunCiFlagName = 'no-run-ci';

/// fix
var fixFlagName = 'fix';

/// ignore sdk constraints
var ignoreSdkConstraintsFlagName = 'ignore-sdk-constraints';

/// min sdk.
var minSdkOptionName = 'min-sdk';

/// max sdk.
var maxSdkOptionName = 'max-sdk';

/// default concurrency.
var defaultConcurrency = 1;

extension _ArgResults on ArgResults {
  T getValue<T>(String key) => this[key] as T;
}

/// Skip ci flag.
const flagSkipRunCi = 'skip-run-ci';

Future<void> main(List<String> arguments) async {
  await runCiMain(arguments);
}

/// Run ci binary main
Future<void> runCiMain(List<String> arguments) async {
  var menuParser = ArgParser()
    ..addFlag('help', abbr: 'h', help: 'Help', negatable: false);
  var configParser = ArgParser()
    ..addFlag(
      flagSkipRunCi,
      negatable: false,
      help:
          'Mark project folder as skipped locally (.local/ must be source control ignored)',
    )
    ..addFlag('help', abbr: 'h', help: 'Help', negatable: false);
  var parser = ArgParser()
    ..addFlag('version', help: 'Application version', negatable: false)
    ..addFlag('verbose', abbr: 'v', help: 'Verbose mode', negatable: false)
    ..addFlag('no-format', help: 'No format test', negatable: false)
    ..addFlag('no-test', help: 'No test ran', negatable: false)
    ..addFlag('no-analyze', help: 'No analyze performed', negatable: false)
    ..addFlag(
      'no-fatal-warnings',
      help:
          'Analyze fails on errors only, warnings and infos are reported (i.e. after a pub downgrade)',
      negatable: false,
    )
    ..addFlag('no-build', help: 'No build performed', negatable: false)
    ..addFlag(
      'no-web-build',
      help:
          'No web build (flutter build web, webdev build), the other builds run',
      negatable: false,
    )
    ..addFlag(
      'no-cleanup',
      help:
          'No cleanup after the tests and the build (\'tool/dev_build_cleanup.dart\' not run, the build/ folder they created is kept)',
      negatable: false,
    )
    ..addFlag(
      'skip-flutter',
      help:
          'Skip the packages that need flutter (a flutter package, every package of a pub workspace holding one): only dart is run',
      negatable: false,
    )
    ..addFlag('no-pub-get', help: 'No pub get first', negatable: false)
    ..addFlag('vm-test', help: 'VM test only', negatable: false)
    ..addFlag('no-vm-test', help: 'No VM test', negatable: false)
    ..addFlag('no-browser-test', help: 'No Browser test', negatable: false)
    ..addFlag('chrome-js-test', help: 'Only Chrome dart2js', negatable: false)
    ..addFlag('no-node-test', help: 'No Node test', negatable: false)
    ..addFlag('no-npm-install', help: 'No NPM install', negatable: false)
    ..addFlag(
      'no-override',
      help: 'Do not run \'tool/run_ci_override.dart\' if found',
      negatable: false,
    )
    ..addFlag(
      'ignore-errors',
      abbr: 'i',
      help:
          'Ignore errors (stop the current package but run the other packages)',
      negatable: false,
    )
    ..addFlag('format', help: 'Format only', negatable: false)
    ..addFlag('test', help: 'Test only', negatable: false)
    ..addFlag('analyze', help: 'Analyze only', negatable: false)
    ..addFlag(
      fixFlagName,
      help: 'Fix basic issues (run dart format and dart fix)',
      negatable: false,
    )
    ..addFlag(
      'build',
      help: 'Build only (all the builds available, only web for now)',
      negatable: false,
    )
    ..addFlag(
      'web-build',
      help: 'Web build only (flutter build web, webdev build)',
      negatable: false,
    )
    ..addFlag('pub-get', help: 'Get only', negatable: false)
    ..addFlag('pub-upgrade', help: 'Run pub upgrade only', negatable: false)
    ..addFlag('pub-downgrade', help: 'Run pub downgrade only', negatable: false)
    ..addFlag('offline', help: 'Offline', negatable: false)
    ..addFlag(prjInfoFlagName, help: 'Project info', negatable: false)
    ..addFlag(noRunCiFlagName, help: 'No ci is executed', negatable: false)
    ..addFlag('dry-run', help: 'Dry run', negatable: false)
    ..addOption(
      'concurrency',
      abbr: 'j',
      help: 'Package concurrency (poolSize)',
      defaultsTo: '$defaultConcurrency',
    )
    ..addFlag(
      'recursive',
      help: 'Recursive (try to find dart/flutter project recursively',
      defaultsTo: true,
      negatable: true,
    )
    ..addFlag(
      ignoreSdkConstraintsFlagName,
      help: 'Ignore SDK constraints when selecting projects',
      negatable: false,
    )
    ..addOption(
      minSdkOptionName,
      help: 'Minimum SDK version constraints (ex: \'>=2.12.0 <3.0.0\')',
    )
    ..addOption(
      maxSdkOptionName,
      help: 'Maximum SDK version constraints (ex: \'>=2.12.0 <3.0.0\')',
    )
    ..addFlag(
      printPathFlagName,
      help: 'Just print the package path (no action)',
      negatable: false,
    )
    ..addFlag('help', abbr: 'h', help: 'Help', negatable: false)
    ..addCommand('config', configParser)
    ..addCommand('menu', menuParser);
  var result = parser.parse(arguments);
  var paths = result.rest.isEmpty ? ['.'] : result.rest;

  if (result['version'] as bool) {
    printVersion();
    exit(0);
  }
  var command = result.command?.name;
  if (command == 'config') {
    var configResult = result.command!;

    if (configResult.flag('help')) {
      printVersion();
      stdout.writeln();
      stdout.writeln(
        'Usage: dart run dev_build:run_ci config [<flags>] [<path>...]',
      );
      stdout.writeln();
      stdout.writeln(configParser.usage);
      exit(0);
    }
    var skipRunCi = configResult[flagSkipRunCi] as bool;
    if (skipRunCi) {
      // The paths given after the command (`config --skip-run-ci <path>`),
      // the current folder by default.
      var configPaths = configResult.rest.isEmpty ? paths : configResult.rest;
      for (var path in configPaths) {
        var file = File(join(path, skipRunCiFilePath));
        if (!file.existsSync()) {
          stdout.writeln('creating ${file.path}');
          await file.parent.create(recursive: true);
          await file.writeAsString('');
        } else {
          stdout.writeln('file ${file.path} exists');
        }
      }
    }
    return;
  } else if (command == 'menu') {
    var menuResult = result.command!;

    if (menuResult.flag('help')) {
      printVersion();
      stdout.writeln();
      stdout.writeln('Usage: run_ci menu [<arguments>]');
      stdout.writeln();
      stdout.writeln(menuParser.usage);
      exit(0);
    }
    initMenuConsole([]);
    runCiMenu('.');
    return;
  }
  if (result.flag('help')) {
    printVersion();
    stdout.writeln();
    stdout.writeln('Usage: dart run dev_build:run_ci [<path>...] [<flags>]');
    stdout.writeln(
      '       dart run dev_build:run_ci config [<flags>] [<path>...]',
    );
    stdout.writeln('       dart run dev_build:run_ci menu');
    stdout.writeln();
    stdout.writeln('Commands:');
    stdout.writeln('  config    Local configuration (--skip-run-ci)');
    stdout.writeln('  menu      Interactive menu of the run_ci actions');
    stdout.writeln();
    stdout.writeln(parser.usage);
    exit(0);
  }
  var verbose = result['verbose'] as bool;
  var offline = result['offline'] as bool;
  var noFormat = result['no-format'] as bool;
  var noTest = result['no-test'] as bool;
  var noAnalyze = result['no-analyze'] as bool;
  var noFatalWarnings = result.flag('no-fatal-warnings');
  var noBuild = result['no-build'] as bool;
  var noCleanup = result.flag('no-cleanup');
  var noWebBuild = result.flag('no-web-build');
  var webBuildOnly = result.flag('web-build');
  var skipFlutter = result.flag('skip-flutter');
  var noPubGet = result['no-pub-get'] as bool;
  var vmTestOnly = result.flag('vm-test');
  var noVmTest = result['no-vm-test'] as bool;
  var noNodeTest = result['no-node-test'] as bool;
  var noBrowserTest = result['no-browser-test'] as bool;
  var chromeJsTestOnly = result.flag('chrome-js-test');
  var noNpmInstall = result['no-npm-install'] as bool;
  var noOverride = result['no-override'] as bool;
  var formatOnly = result['format'] as bool;
  var testOnly = result['test'] as bool;
  var analyzeOnly = result['analyze'] as bool;
  var buildOnly = result['build'] as bool;
  var pubGetOnly = result['pub-get'] as bool;
  var pubUpgradeOnly = result['pub-upgrade'] as bool;
  var pubDowngradeOnly = result['pub-downgrade'] as bool;
  var dryRun = result['dry-run'] as bool;
  var ignoreErrors = result['ignore-errors'] as bool;
  // default to true
  var recursive = result['recursive'] as bool;
  var prjInfo = result[prjInfoFlagName] as bool;
  var noRunCi = result.getValue<bool>(noRunCiFlagName);
  var ignoreSdkConstraints = result.getValue<bool>(
    ignoreSdkConstraintsFlagName,
  );
  var minSdkVersion = result.getValue<String?>(minSdkOptionName);
  var maxSdkVersion = result.getValue<String?>(maxSdkOptionName);
  var printPath = result.getValue<bool>(printPathFlagName);
  var fixOnly = result.getValue<bool>(fixFlagName);

  var poolSize =
      int.tryParse(result.getValue<String>('concurrency')) ??
      defaultConcurrency;

  FilterDartProjectOptions? filterDartProjectOptions;
  if (ignoreSdkConstraints) {
    filterDartProjectOptions = FilterDartProjectOptions(
      ignoreSdkConstraints: ignoreSdkConstraints,
    );
  } else if (minSdkVersion != null || maxSdkVersion != null) {
    filterDartProjectOptions = FilterDartProjectOptions(
      minSdk: minSdkVersion != null
          ? VersionBoundaries.parse(minSdkVersion)
          : null,
      maxSdk: maxSdkVersion != null
          ? VersionBoundaries.parse(maxSdkVersion)
          : null,
    );
  }
  var options = PackageRunCiOptions(
    verbose: verbose,
    offline: offline,
    noFormat: noFormat,
    noTest: noTest,
    noAnalyze: noAnalyze,
    noFatalWarnings: noFatalWarnings,
    noBuild: noBuild,
    noCleanup: noCleanup,
    noWebBuild: noWebBuild,
    webBuildOnly: webBuildOnly,
    skipFlutter: skipFlutter,
    noPubGet: noPubGet,
    noVmTest: noVmTest,
    vmTestOnly: vmTestOnly,
    noNodeTest: noNodeTest,
    noNpmInstall: noNpmInstall,
    noBrowserTest: noBrowserTest,
    chromeJsTestOnly: chromeJsTestOnly,
    formatOnly: formatOnly,
    testOnly: testOnly,
    buildOnly: buildOnly,
    analyzeOnly: analyzeOnly,
    pubGetOnly: pubGetOnly,
    pubUpgradeOnly: pubUpgradeOnly,
    pubDowngradeOnly: pubDowngradeOnly,
    fixOnly: fixOnly,
    noOverride: noOverride,
    dryRun: dryRun,
    prjInfo: prjInfo,
    noRunCi: noRunCi,
    ignoreErrors: ignoreErrors,
    filterDartProjectOptions: filterDartProjectOptions,
    printPath: printPath,
  );

  Future runDir(String dir) async {
    await singlePackageRunCi(dir, options: options);
  }

  try {
    /// Init a cache to prevent running multiple times the same get/downgrade/upgrade command
    runCiInitPubWorkspacesCache();
    if (recursive) {
      for (var path in paths) {
        await packageRunCiImpl(
          path,
          options,
          recursive: recursive,
          poolSize: poolSize,
        );
      }
    } else {
      for (var path in paths) {
        if (!(await isPubPackageRoot(
          path,
          filterDartProjectOptions: filterDartProjectOptions,
        ))) {
          stderr.writeln(
            '${absolute(path)} not a dart package, use --recursive option',
          );
          exit(1);
        } else {
          await runDir(path);
        }
      }
    }
    if (ignoreErrors) {
      stdout.writeln('run_ci done ignoring errors.');
    }
  } catch (e) {
    if (e is ShellException) {
      void writeHeader() {
        stderr.writeln(List.generate(64, (_) => '#').join());
      }

      writeHeader();
      stderr.writeln('run_ci failed $e');
      writeHeader();
      stderr.writeln();
      stderr.write(e.toDebugString());
    }
    rethrow;
  }
  // var pubspecYaml = pathGetPubspecYamlMap(packageDir)
}
