import 'package:dev_build/build_support.dart';
import 'package:dev_build/shell.dart';
import 'package:dev_build/src/package/package.dart'
    show pubspecYamlNeedsFlutterSdk;
import 'package:dev_build/src/run_ci.dart';
import 'package:path/path.dart';
import 'package:process_run/stdio.dart';
import 'package:pub_semver/pub_semver.dart';

/// Pub io options
class PubIoPackageOptions {
  /// Pub io package options
  PubIoPackageOptions({this.verbose = false});

  /// Verbose
  final bool verbose;
}

/// Pub io package
class PubIoPackage {
  /// Pub io package
  PubIoPackage(this.path, {PubIoPackageOptions? options})
    : options = options ?? PubIoPackageOptions();

  /// Options
  final PubIoPackageOptions options;

  /// Path
  final String path;

  Map<String, Object?>? _packageConfigMap;

  /// The package that makes this one need flutter (itself or a package of its
  /// workspace), null if it does not need flutter.
  String? _flutterPackagePath;

  /// Read and cache package config map
  Future<Map<String, Object?>> readPackageConfigMap() async {
    _packageConfigMap = await pathGetPackageConfigMap(path);
    return _packageConfigMap!;
  }

  // {
  //   "configVersion": 2,
  //   "packages": [
  //     {
  //       "name": "dart_flutter_team_lints",
  //       "rootUri": "file:///home/alex/.pub-cache/hosted/pub.dev/dart_flutter_team_lints-3.2.0",
  //       "packageUri": "lib/",
  //       "languageVersion": "3.5"
  //     },
  /// Get resolved dependency list
  Future<List<String>> getResolvedDependencies() async {
    var packageConfigMap = _packageConfigMap ??=
        await cachedOrGetPackageConfigMap();

    var packages = List.of(packageConfigGetPackages(packageConfigMap))..sort();
    return packages;
  }

  /// Get resolved package path
  Future<String?> getResolvedPackagePath(String package) async {
    var packageConfigMap = _packageConfigMap ??=
        await cachedOrGetPackageConfigMap();

    var packages = pathPackageConfigMapGetPackagePath(
      path,
      packageConfigMap,
      package,
    );

    return packages;
  }

  /// Cached or get package config map
  Future<Map<String, Object?>> cachedOrGetPackageConfigMap() async {
    _packageConfigMap ??= await readPackageConfigMap();
    return _packageConfigMap!;
  }

  /// Shell
  late var shell = Shell(workingDirectory: path);

  /// Ready (pubspec.yaml loaded)
  late final ready = () async {
    pubspecYaml = await pathGetPubspecYamlMap(path);
    // stdout.writeln('${normalize(absolute(path))}:');
    isFlutter = pubspecYamlSupportsFlutter(pubspecYaml);
    if (pubspecYamlNeedsFlutterSdk(pubspecYaml)) {
      _flutterPackagePath = path;
    } else if (isWorkspace || hasWorkspaceResolution) {
      try {
        // Find all projects, the root first (a member of a workspace whose
        // root needs flutter).
        var workspace = await getWorkspaceRootPath();
        var pubspecYaml = await pathGetPubspecYamlMap(workspace);
        var projects = pubspecYaml['workspace'];
        if (pubspecYamlNeedsFlutterSdk(pubspecYaml)) {
          _flutterPackagePath = workspace;
        } else if (projects is List) {
          for (var project in projects) {
            var projectPath = join(workspace, project.toString());
            var projectPubspecYaml = await pathGetPubspecYamlMap(projectPath);
            if (pubspecYamlNeedsFlutterSdk(projectPubspecYaml)) {
              _flutterPackagePath = projectPath;
              break;
            }
          }
        }
      } catch (e) {
        stderr.writeln('Error: $e trying to find workspace info');
      }
    }
  }();

  /// Ok when ready
  late Map<String, Object?> pubspecYaml;

  /// Get the package Version (or null) from pubspec.yaml
  Version? get versionOrNull => pubspecYamlGetVersionOrNull(pubspecYaml);

  /// True for workspace
  bool get isWorkspace => pubspecYamlIsWorkspaceRoot(pubspecYaml);

  /// True if it has workspace resolution
  bool get hasWorkspaceResolution =>
      pubspecYamlHasWorkspaceResolution(pubspecYaml);

  /// Get the workspace root path (only if isWorkspace or hasWorkspaceResolution)
  Future<String> getWorkspaceRootPath() async {
    if (isWorkspace) {
      return path;
    } else {
      var parent = normalize(absolute(path));
      while (true) {
        var newParent = dirname(parent);
        if (newParent == parent) {
          break;
        }
        parent = newParent;
        if (isPubPackageRootSync(parent)) {
          var pubspecYaml = await pathGetPubspecYamlMap(parent);
          if (pubspecYamlIsWorkspaceRoot(pubspecYaml)) {
            return parent;
          }
        }
      }
    }
    throw StateError('No workspace root found');
  }

  /// True for flutter project
  late final bool isFlutter;

  /// True if the package needs flutter (when ready): its `pub get` needs the
  /// flutter sdk (the flutter dependency as [isFlutter], another dependency
  /// from the flutter sdk such as `flutter_test`, a `flutter` constraint in
  /// its `environment`), or it belongs to a pub workspace, as its root or as
  /// a member, with such a package: a workspace has a single resolution. Its
  /// pub commands are then `flutter pub` ([dofPub]).
  bool get needsFlutter => _flutterPackagePath != null;

  /// Dart or flutter
  String get dof => isFlutter ? 'flutter' : 'dart';

  /// shell environment
  ShellEnvironment get shellEnvironment =>
      needsFlutter ? flutterDartShellEnvironment : ShellEnvironment();

  /// Dart pub of flutter pub (handles workspace), `flutter pub` when
  /// [needsFlutter].
  String get dofPub => '${needsFlutter ? 'flutter' : 'dart'} pub';

  /// Pub get
  Future<void> pubGet({bool? offline}) async {
    _packageConfigMap = null;
    await shell.run('$dofPub get${offline == true ? ' --offline' : ''}');
  }

  /// Pub upgrade
  Future<void> pubUpgrade({bool? offline}) async {
    _packageConfigMap = null;
    await shell.run('$dofPub upgrade${offline == true ? ' --offline' : ''}');
  }

  /// Pub downgrade
  Future<void> pubDowngrade({bool? offline}) async {
    _packageConfigMap = null;
    await shell.run('$dofPub downgrade${offline == true ? ' --offline' : ''}');
  }

  List<String>? _filteredDartDirs;

  /// Top level dart dirs (cached)
  Future<List<String>> getFilteredDartDirs() async =>
      _filteredDartDirs ??= await filterTopLevelDartDirs(path);

  /// Format the code (dart format)
  Future<void> format() => _format(fix: true);

  /// Check the format, throws if some files need formatting.
  Future<void> checkFormat() => _format(fix: false);

  Future<void> _format({required bool fix}) async {
    await ready;
    if (isWorkspace) {
      return;
    }
    var filteredDartDirsArg = (await getFilteredDartDirs()).join(' ');
    // Needed otherwise formatter is stuck
    if (filteredDartDirsArg.isEmpty) {
      filteredDartDirsArg = '.';
    }
    // Even for flutter we use `dart format`, before flutter 3.7 `flutter format` was allowed
    if (fix) {
      await shell.run('''
      # Format
      dart format $filteredDartDirsArg
''');
    } else {
      await shell.run('''
      # Check Formatting
      dart format --set-exit-if-changed $filteredDartDirsArg
''');
    }
  }

  /// List dependencies
  Future<void> dumpDeps() async {
    var deps = await getResolvedDependencies();
    for (var dep in deps) {
      var packagePath = await getResolvedPackagePath(dep);
      if (packagePath != null) {
        stdout.writeln('$dep: $packagePath');
      } else {
        stdout.writeln('$dep: not found');
      }
    }
  }

  @override
  String toString() => 'PubIoPackage($path)';
}

/// Internal (not exported): the path of the package that makes [package]
/// need flutter (when ready), [package] itself ([PubIoPackage.path]) or the
/// first package needing the flutter sdk found in its pub workspace; null
/// when [package] does not need flutter ([PubIoPackage.needsFlutter] false).
/// Used by the `run_ci` skip messages.
String? pubIoPackageFlutterPackagePath(PubIoPackage package) =>
    package._flutterPackagePath;
