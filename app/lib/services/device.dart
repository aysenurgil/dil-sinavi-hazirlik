import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'services.dart';

/// The phone's own British English voice.
class DeviceSpeech implements Speech {
  FlutterTts? _tts;

  @override
  Future<void> say(String english) async {
    try {
      var tts = _tts;
      if (tts == null) {
        tts = _tts = FlutterTts();
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          await tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [IosTextToSpeechAudioCategoryOptions.duckOthers]);
        }
        await tts.setLanguage('en-GB');
        await tts.setSpeechRate(.45);
      }
      await tts.stop();
      await tts.speak(english);
    } catch (e) {
      debugPrint('speech unavailable: $e');
    }
  }
}

class DeviceReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  Future<void> _init() => _ready ??= () async {
        tzdata.initializeTimeZones();
        try {
          tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
        } catch (_) {
          tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
        }
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('ic_notification'),
            iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
          ),
        );
      }();

  @override
  Future<bool> askPermission() async {
    await _init();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true) ?? false;
    }
    return await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> schedule(List<DateTime> times) async {
    try {
      await _init();
      await _plugin.cancelAllPendingNotifications();
      for (final (i, t) in times.indexed) {
        await _plugin.zonedSchedule(
          id: i,
          title: 'Bugünkü kelimelerin hazır',
          body: 'Birkaç dakikada tamamlayabilirsin.',
          scheduledDate: tz.TZDateTime(tz.local, t.year, t.month, t.day, t.hour, t.minute),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails('daily', 'Günlük hatırlatma', channelDescription: 'Seçtiğin saatte günde en çok bir hatırlatma'),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('reminders unavailable: $e');
    }
  }
}
