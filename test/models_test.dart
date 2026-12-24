import 'package:flutter_test/flutter_test.dart';
import 'package:focus_guard/data/blocked_app.dart';
import 'package:focus_guard/data/daily_stat.dart';
import 'package:focus_guard/data/profile_config.dart';
import 'package:focus_guard/data/seed_data.dart';
import 'package:focus_guard/services/blocking_bridge.dart';
import 'package:focus_guard/services/blocking_bridge_windows.dart';
import 'package:focus_guard/state/focus_controller.dart';
import 'package:focus_guard/utils/formatters.dart';

void main() {
  group('BlockedApp', () {
    test('round-trips through JSON', () {
      const BlockedApp app = BlockedApp(
        id: 'instagram',
        name: 'Instagram',
        category: AppCategory.social,
        blockedCount: 12,
        enabled: false,
      );

      final BlockedApp restored = BlockedApp.fromJson(app.toJson());

      expect(restored.id, 'instagram');
      expect(restored.name, 'Instagram');
      expect(restored.category, AppCategory.social);
      expect(restored.enabled, isFalse);
      expect(restored.blockedCount, 12);
    });

    test('keeps the Android package through JSON', () {
      const BlockedApp app = BlockedApp(
        id: 'instagram',
        name: 'Instagram',
        category: AppCategory.social,
        packageName: 'com.instagram.android',
      );

      expect(app.isEnforceable, isTrue);
      expect(
        BlockedApp.fromJson(app.toJson()).packageName,
        'com.instagram.android',
      );
    });

    test('keeps the Windows executable through JSON', () {
      const BlockedApp app = BlockedApp(
        id: 'chrome',
        name: 'Chrome',
        category: AppCategory.news,
        packageName: 'com.android.chrome',
        windowsExecutable: 'chrome.exe',
      );

      expect(app.isEnforceableOnWindows, isTrue);
      expect(
        BlockedApp.fromJson(app.toJson()).windowsExecutable,
        'chrome.exe',
      );
    });

    test('a mobile-only entry is not enforced on Windows', () {
      const BlockedApp app = BlockedApp(
        id: 'youtube',
        name: 'YouTube',
        category: AppCategory.video,
        packageName: 'com.google.android.youtube',
      );

      expect(app.isEnforceable, isTrue);
      expect(app.isEnforceableOnWindows, isFalse);
    });

    test('an entry without a package cannot be enforced', () {
      const BlockedApp app = BlockedApp(
        id: 'mystery',
        name: 'Mystery',
        category: AppCategory.other,
      );

      expect(app.packageName, isEmpty);
      expect(app.isEnforceable, isFalse);
    });

    test('falls back to the other category for unknown values', () {
      final BlockedApp app = BlockedApp.fromJson(<String, dynamic>{
        'id': 'mystery',
        'name': 'Mystery',
        'category': 'not-a-category',
      });

      expect(app.category, AppCategory.other);
      expect(app.enabled, isTrue);
      expect(app.blockedCount, 0);
    });
  });

  group('DailyStat', () {
    test('round-trips through JSON', () {
      final DailyStat stat = DailyStat(
        date: DateTime(2026, 12, 24),
        blocks: 9,
        focusMinutes: 50,
      );

      final DailyStat restored = DailyStat.fromJson(stat.toJson());

      expect(restored.date, DateTime(2026, 12, 24));
      expect(restored.blocks, 9);
      expect(restored.focusMinutes, 50);
    });

    test('copyWith keeps the date', () {
      final DailyStat stat = DailyStat(
        date: DateTime(2026, 12, 24),
        blocks: 9,
        focusMinutes: 50,
      );

      expect(stat.copyWith(blocks: 3).date, stat.date);
      expect(stat.copyWith(blocks: 3).blocks, 3);
      expect(stat.copyWith(focusMinutes: 80).focusMinutes, 80);
    });
  });

  group('ProfileConfig', () {
    test('round-trips through JSON', () {
      const ProfileConfig profile = ProfileConfig(
        id: 'work',
        name: 'Work',
        appIds: <String>['instagram', 'x'],
      );

      final ProfileConfig restored = ProfileConfig.fromJson(profile.toJson());

      expect(restored.id, 'work');
      expect(restored.name, 'Work');
      expect(restored.appIds, <String>['instagram', 'x']);
      expect(restored.appCount, 2);
      expect(restored.blocks('instagram'), isTrue);
      expect(restored.blocks('youtube'), isFalse);
    });

    test('toggleApp adds then removes an id', () {
      const ProfileConfig profile = ProfileConfig(
        id: 'sleep',
        name: 'Sleep',
        appIds: <String>['youtube'],
      );

      final ProfileConfig added = profile.toggleApp('reddit');
      expect(added.appIds, <String>['youtube', 'reddit']);

      final ProfileConfig removed = added.toggleApp('youtube');
      expect(removed.appIds, <String>['reddit']);
      // The original is untouched.
      expect(profile.appIds, <String>['youtube']);
    });

    test('survives a payload from an older or broken build', () {
      final ProfileConfig profile = ProfileConfig.fromJson(<String, dynamic>{
        'id': 'study',
        'appIds': 'not-a-list',
      });

      expect(profile.name, 'Study');
      expect(profile.appIds, isEmpty);
    });
  });

  group('seed data', () {
    test('every profile only references real blocklist entries', () {
      final Set<String> ids = seedBlockedApps
          .map((BlockedApp app) => app.id)
          .toSet();

      expect(seedProfiles, hasLength(3));
      for (final BlockedApp app in seedBlockedApps) {
        expect(app.packageName, isNotEmpty, reason: '${app.name} has no package');
      }
      final List<BlockedApp> desktop = seedBlockedApps
          .where((BlockedApp app) => app.isEnforceableOnWindows)
          .toList();
      expect(desktop.length, greaterThanOrEqualTo(3));
      for (final ProfileConfig profile in seedProfiles) {
        for (final String appId in profile.appIds) {
          expect(ids, contains(appId));
        }
      }
    });
  });

  group('formatters', () {
    test('formatMinutes switches to hours', () {
      expect(formatMinutes(45), '45 min');
      expect(formatMinutes(120), '2h');
      expect(formatMinutes(135), '2h 15m');
    });

    test('formatClock pads the seconds', () {
      expect(formatClock(65), '1:05');
      expect(formatClock(1500), '25:00');
      expect(formatClock(-4), '0:00');
    });

    test('fullDate reads like a calendar app', () {
      expect(fullDate(DateTime(2026, 12, 24)), 'Thursday, 24 December');
      expect(weekdayShort(DateTime(2026, 12, 24)), 'Thu');
    });

    test('shortDate fits in the home-screen pill', () {
      expect(shortDate(DateTime(2026, 12, 24)), 'Thu, 24 Dec');
      expect(shortDate(DateTime(2026, 1, 5)), 'Mon, 5 Jan');
    });

    test('formatHms always shows two digits per field', () {
      expect(formatHms(Duration.zero), '00:00:00');
      expect(formatHms(const Duration(seconds: 9)), '00:00:09');
      expect(formatHms(const Duration(minutes: 25, seconds: 3)), '00:25:03');
      expect(formatHms(const Duration(hours: 2, minutes: 5)), '02:05:00');
      expect(formatHms(const Duration(seconds: -30)), '00:00:00');
    });
  });

  group('BlockingPermissions', () {
    test('reads the four flags Android sends back', () {
      final BlockingPermissions permissions = BlockingPermissions.fromMap(
        <Object?, Object?>{
          'accessibility': true,
          'usageAccess': true,
          'overlay': false,
          'notifications': true,
        },
      );

      expect(permissions.accessibility, isTrue);
      expect(permissions.usageAccess, isTrue);
      expect(permissions.overlay, isFalse);
      expect(permissions.notifications, isTrue);
      expect(permissions.grantedCount, 3);
      expect(permissions.canBlock, isFalse);
      expect(permissions.allGranted, isFalse);
    });

    test('everything granted means the blocklist can be enforced', () {
      const BlockingPermissions permissions = BlockingPermissions(
        accessibility: true,
        usageAccess: true,
        overlay: true,
        notifications: true,
      );

      expect(permissions.grantedCount, BlockingPermissions.totalCount);
      expect(permissions.canBlock, isTrue);
      expect(permissions.allGranted, isTrue);
    });

    test('a missing or malformed reply grants nothing', () {
      expect(BlockingPermissions.fromMap(null).grantedCount, 0);
      expect(BlockingPermissions.fromMap('nope').grantedCount, 0);
    });
  });

  group('WindowsBlockEvent', () {
    test('parses a blocked line from the helper', () {
      final WindowsBlockEvent? event = WindowsBlockEvent.tryParse(
        '{"type":"blocked","exe":"chrome.exe","pid":9988,"at":1735000000000}',
      );

      expect(event, isNotNull);
      expect(event!.executable, 'chrome.exe');
      expect(event.displayName, 'Chrome');
    });

    test('ignores anything that is not a blocked line', () {
      expect(WindowsBlockEvent.tryParse('not json'), isNull);
      expect(WindowsBlockEvent.tryParse('{"type":"started"}'), isNull);
      expect(WindowsBlockEvent.tryParse('{"type":"blocked"}'), isNull);
    });

    test('keeps the case an executable already has', () {
      final WindowsBlockEvent? event = WindowsBlockEvent.tryParse(
        '{"type":"blocked","exe":"WhatsApp.exe","at":1735000000000}',
      );

      expect(event?.displayName, 'WhatsApp');
    });
  });

  group('WindowsBlockerStatus', () {
    test('counts the three Windows rows', () {
      const WindowsBlockerStatus status = WindowsBlockerStatus(
        helperPath: r'C:\FocusGuard\FocusGuardBlocker.exe',
        running: true,
        elevated: false,
        autoStart: true,
      );

      expect(status.helperFound, isTrue);
      expect(status.canBlock, isTrue);
      expect(status.grantedCount, 2);
      expect(WindowsBlockerStatus.totalCount, 3);
      expect(status.allGranted, isFalse);
    });

    test('a missing helper cannot block anything', () {
      const WindowsBlockerStatus status = WindowsBlockerStatus();

      expect(status.helperFound, isFalse);
      expect(status.canBlock, isFalse);
      expect(status.grantedCount, 0);
    });
  });

  group('FocusController', () {
    test('runs the 50 / 10 Pomodoro cycle by default', () {
      final FocusController focus = FocusController();

      expect(focus.phase.value, FocusPhase.focus);
      expect(focus.focusLength, const Duration(minutes: 50));
      expect(focus.breakLength, const Duration(minutes: 10));
      expect(focus.isBreak, isFalse);
      expect(focus.remaining, const Duration(minutes: 50));

      focus.dispose();
    });

    test('advancePhase walks focus → break → focus', () {
      final FocusController focus = FocusController(
        focusLength: const Duration(minutes: 4),
      );

      focus.advancePhase();
      expect(focus.isBreak, isTrue);
      expect(focus.phaseLength, const Duration(minutes: 10));
      expect(focus.remaining, focus.breakLength);

      focus.advancePhase();
      expect(focus.isBreak, isFalse);
      expect(focus.remaining, const Duration(minutes: 4));

      focus.dispose();
    });

    test('reset puts the cycle back on focus', () {
      final FocusController focus = FocusController();

      focus.advancePhase();
      expect(focus.isBreak, isTrue);

      focus.reset();
      expect(focus.isBreak, isFalse);
      expect(focus.remaining, focus.focusLength);
      expect(focus.elapsed.value, Duration.zero);

      focus.dispose();
    });
  });
}
