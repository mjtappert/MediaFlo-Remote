import 'dart:async';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../api/remote_api.dart';
import '../data/computer_store.dart';
import '../data/storage.dart';
import 'app_prefs.dart';
import 'notifier.dart';

/// The background check, as registered in ios/Runner/AppDelegate.swift and Info.plist.
const checkTask = 'com.mjtappert.mediaflo_remote.check';

/// Local notifications on this phone: what is new on each computer, told from the app while it is in the background
/// and from a check the phone runs now and then (at most every 15 minutes, and less often as the phone decides).
class Notifications {
  Notifications._();
  static final Notifications shared = Notifications._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  int _next = 0;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
    );
  }

  /// Asks to show notifications, where the phone asks (Android 13 and later, and iOS).
  Future<void> ask() async {
    try {
      await init();
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
      await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true);
    } on Exception {
      // Without notifications here (or in a test), nothing is asked.
    }
  }

  Future<void> show(List<Note> notes) async {
    if (notes.isEmpty) return;
    await init();
    for (final note in notes) {
      await _plugin.show(
        _next++ % 1000,
        note.title,
        note.body,
        const NotificationDetails(
          android: AndroidNotificationDetails('mediaflo', 'MediaFlo', channelDescription: 'Automation, plugins, and files that need a look'),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }

  /// Starts or stops the background check, as Settings, Notifications is turned on or off.
  Future<void> schedule(bool on) async {
    try {
      await Workmanager().initialize(backgroundCheck);
      if (on) {
        await Workmanager().registerPeriodicTask(checkTask, checkTask,
            frequency: const Duration(minutes: 15),
            constraints: Constraints(networkType: NetworkType.connected),
            existingWorkPolicy: ExistingPeriodicWorkPolicy.keep);
      } else {
        await Workmanager().cancelByUniqueName(checkTask);
      }
    } on Exception {
      // A phone without background work (or a test) just doesn't check in the background.
    }
  }
}

/// Asks each computer what it is doing and tells what is new since last time, if notifications are on.
Future<void> checkComputers(ComputerStore computers, Storage prefs) async {
  final app = AppPrefs(prefs);
  await app.load();
  if (!app.notifications) return;
  final snapshots = SnapshotStore(prefs);
  final notes = <Note>[];
  for (final computer in computers.computers) {
    try {
      final state = await RemoteApi(computer).fetchState().timeout(const Duration(seconds: 20));
      notes.addAll(await snapshots.observe(computer.id, computer.name, state));
    } on Object {
      // Not reachable now; the next check asks again.
    }
  }
  await Notifications.shared.show(notes);
}

/// Where the phone starts the background check, in an isolate of its own.
@pragma('vm:entry-point')
void backgroundCheck() {
  Workmanager().executeTask((task, _) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    final computers = ComputerStore(SecureStorage());
    await computers.load();
    await checkComputers(computers, PrefsStorage(await SharedPreferences.getInstance()));
    return true;
  });
}
