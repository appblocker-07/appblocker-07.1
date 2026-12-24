import 'blocked_app.dart';
import 'profile_config.dart';

/// The blocklist FocusGuard starts with on a fresh install.
///
/// Every seed carries the real Android package name, which is what the native
/// accessibility service matches the foreground app against, plus a Windows
/// executable wherever the app actually ships a desktop build. Entries without
/// one are enforce-able on Android only.
const List<BlockedApp> seedBlockedApps = <BlockedApp>[
  BlockedApp(
    id: 'instagram',
    name: 'Instagram',
    category: AppCategory.social,
    blockedCount: 48,
    packageName: 'com.instagram.android',
    windowsExecutable: 'Instagram.exe',
  ),
  BlockedApp(
    id: 'youtube',
    name: 'YouTube',
    category: AppCategory.video,
    blockedCount: 27,
    packageName: 'com.google.android.youtube',
  ),
  BlockedApp(
    id: 'whatsapp',
    name: 'WhatsApp',
    category: AppCategory.messaging,
    blockedCount: 12,
    packageName: 'com.whatsapp',
    windowsExecutable: 'WhatsApp.exe',
  ),
  BlockedApp(
    id: 'games',
    name: 'Games',
    category: AppCategory.games,
    blockedCount: 34,
    packageName: 'com.mobile.legends',
  ),
  BlockedApp(
    id: 'chrome',
    name: 'Chrome',
    category: AppCategory.news,
    blockedCount: 19,
    packageName: 'com.android.chrome',
    windowsExecutable: 'chrome.exe',
  ),
  BlockedApp(
    id: 'tiktok',
    name: 'TikTok',
    category: AppCategory.video,
    blockedCount: 36,
    packageName: 'com.zhiliaoapp.musically',
    windowsExecutable: 'TikTok.exe',
  ),
  BlockedApp(
    id: 'x',
    name: 'X',
    category: AppCategory.news,
    blockedCount: 9,
    packageName: 'com.twitter.android',
  ),
  BlockedApp(
    id: 'reddit',
    name: 'Reddit',
    category: AppCategory.news,
    blockedCount: 14,
    packageName: 'com.reddit.frontpage',
  ),
];

/// The three focus modes every install starts with, each with its own
/// blocklist of app ids from [seedBlockedApps].
const List<ProfileConfig> seedProfiles = <ProfileConfig>[
  ProfileConfig(
    id: 'study',
    name: 'Study',
    appIds: <String>['instagram', 'tiktok', 'youtube', 'games'],
  ),
  ProfileConfig(
    id: 'work',
    name: 'Work',
    appIds: <String>['instagram', 'tiktok', 'x', 'reddit'],
  ),
  ProfileConfig(
    id: 'sleep',
    name: 'Sleep',
    appIds: <String>['youtube', 'tiktok', 'games', 'reddit'],
  ),
];

/// The profile a fresh install starts on.
const String seedActiveProfileId = 'study';

/// Sample block counts for the last seven days (oldest first, today last).
const List<int> seedBlocks = <int>[8, 14, 11, 19, 7, 16, 6];

/// Sample focus minutes for the last seven days (oldest first, today last).
const List<int> seedFocusMinutes = <int>[45, 90, 60, 120, 30, 75, 25];
