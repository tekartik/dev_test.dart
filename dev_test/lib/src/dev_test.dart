import 'package:dev_test/src/dart_test.dart';
import 'package:dev_test/src/description_test.dart';
import 'package:dev_test/src/import_test.dart' show Timeout;
import 'package:matcher/expect.dart' as xp;

/// default implementation is a regular dart test
Test testImplementation = WithDescriptionsTest(DartTest());

/// The names of the enclosing groups and of the running test:
/// `[...groups, test]` in a test body, `[...groups]` in a `setUp`,
/// `tearDown`, `setUpAll`, `tearDownAll` or group body, `[]` at the top
/// level and in an `addTearDown` callback.
List<String> get testDescriptions =>
    (testImplementation is WithTestDescriptions)
    ? (testImplementation as WithTestDescriptions).testDescriptions
    : ['dev_test'];

/// Dev test mixin providing a default implementation for [expect].
mixin DevTestMixin implements Test {
  @override
  void expect(
    Object? actual,
    Object? matcher, {
    String? reason,
    Object? /* String|bool */ skip,
  }) {
    xp.expect(actual, matcher, reason: reason, skip: skip);
  }
}

/// Dart test implementation.
abstract class Test {
  /// Test a function.
  void test(
    String description,
    dynamic Function() body, {
    String? testOn,
    Timeout? timeout,
    Object? skip,
    bool solo = false,
    Map<String, Object?>? onPlatform,
  });

  /// Test a group
  void group(
    String description,
    void Function() body, {
    String? testOn,
    Timeout? timeout,
    Object? skip,
    bool solo = false,
    Map<String, Object?>? onPlatform,
  });

  /// Same as `setUp` of package:test.
  void setUp(dynamic Function() callback);

  /// Same as `tearDown` of package:test.
  void tearDown(dynamic Function() callback);

  /// Same as `setUpAll` of package:test.
  void setUpAll(dynamic Function() callback);

  /// Same as `tearDownAll` of package:test.
  void tearDownAll(dynamic Function() callback);

  /// overriding  [_expect.expect]
  void expect(
    Object? actual,
    Object? matcher, {
    String? reason,
    Object? /* String|bool */ skip,
  });
}

/// Test descriptions.
abstract class WithTestDescriptions {
  /// Test descriptions.
  List<String> get testDescriptions;
}

/// test (see test.dart)
void test(
  String description,
  dynamic Function() body, {
  String? testOn,
  Timeout? timeout,
  Object? skip,
  @Deprecated('Dev only') bool solo = false,
  Map<String, Object?>? onPlatform,
}) {
  testImplementation.test(
    description,
    body,
    testOn: testOn,
    timeout: timeout,
    skip: skip,
    onPlatform: onPlatform,
    // ignore: deprecated_member_use
    solo: solo,
  );
}

/// group (see test.dart)
void group(
  String description,
  void Function() body, {
  String? testOn,
  Timeout? timeout,
  Object? skip,
  @Deprecated('Dev only') bool solo = false,
  Map<String, Object?>? onPlatform,
}) {
  testImplementation.group(
    description,
    body,
    testOn: testOn,
    timeout: timeout,
    skip: skip,
    onPlatform: onPlatform,
    // ignore: deprecated_member_use
    solo: solo,
  );
}

/// Same as `setUp` of package:test.
void setUp(dynamic Function() callback) {
  testImplementation.setUp(callback);
}

/// Same as `tearDown` of package:test.
void tearDown(dynamic Function() callback) {
  testImplementation.tearDown(callback);
}

/// Same as `setUpAll` of package:test.
void setUpAll(dynamic Function() callback) {
  testImplementation.setUpAll(callback);
}

/// Same as `tearDownAll` of package:test.
void tearDownAll(dynamic Function() callback) {
  testImplementation.tearDownAll(callback);
}

/// overriding [_test.expect]
void expect(
  Object? actual,
  Object? matcher, {
  String? reason,
  Object? /* String|bool */ skip,
}) {
  testImplementation.expect(actual, matcher, reason: reason, skip: skip);
}

// Add-ons

///
/// Run the test solo temporarily
/// mark as deprecated so that you don't checkin such code
///
@Deprecated('Dev only')
void
// ignore: non_constant_identifier_names
solo_test(
  String description,
  dynamic Function() body, {
  String? testOn,
  Timeout? timeout,
  Object? skip,
  @Deprecated('Dev only') bool solo = false,
  Map<String, Object?>? onPlatform,
}) {
  testImplementation.test(
    description,
    body,
    testOn: testOn,
    timeout: timeout,
    skip: skip,
    onPlatform: onPlatform,
    // ignore: deprecated_member_use
    solo: true,
  );
}

///
/// Run the group solo temporarily
/// mark as deprecated so that you don't checkin such code
///
@Deprecated('Dev only')
void
// ignore: non_constant_identifier_names
solo_group(
  String description,
  void Function() body, {
  String? testOn,
  Timeout? timeout,
  Object? skip,
  @Deprecated('Dev only') bool solo = false,
  Map<String, Object?>? onPlatform,
}) {
  testImplementation.group(
    description,
    body,
    testOn: testOn,
    timeout: timeout,
    skip: skip,
    onPlatform: onPlatform,
    // ignore: deprecated_member_use
    solo: true,
  );
}

///
/// Skip the test temporarily
/// mark as deprecated so that you don't checkin such code
/// to permanently skip a test use the skip paremeter
///
@Deprecated('Dev only')
void
// ignore: non_constant_identifier_names
skip_test(
  String description,
  dynamic Function() body, {
  String? testOn,
  Timeout? timeout,
  skip,
  @Deprecated('Dev only') bool solo = false,
  Map<String, Object?>? onPlatform,
}) {
  testImplementation.test(
    description,
    body,
    testOn: testOn,
    timeout: timeout,
    skip: true,
    onPlatform: onPlatform,
    // ignore: deprecated_member_use
    solo: solo,
  );
}

///
/// Skip the group temporarily
/// mark as deprecated so that you don't checkin such code
/// to permanently skip a group use the skip paremeter
///
@Deprecated('Dev only')
void
// ignore: non_constant_identifier_names
skip_group(
  String description,
  void Function() body, {
  String? testOn,
  Timeout? timeout,
  skip,
  @Deprecated('Dev only') bool solo = false,
  Map<String, Object?>? onPlatform,
}) {
  testImplementation.group(
    description,
    body,
    testOn: testOn,
    timeout: timeout,
    skip: true,
    onPlatform: onPlatform,
    solo: solo,
  );
}
