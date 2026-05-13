import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@drawable/ic_notification');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: (response) {
        debugPrint('Notificación tocada | Payload: ${response.payload}');
      },
    );

    // ✅ LÍNEA CORREGIDA
    if (Platform.isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    }
  }

  static Future<void> showInstant() async {
    const BigPictureStyleInformation bigPictureStyle =
        BigPictureStyleInformation(
      DrawableResourceAndroidBitmap('@drawable/notification_image'),
      largeIcon: DrawableResourceAndroidBitmap('@drawable/ic_notification'),
      contentTitle: '⚡ Notificación con Imagen',
      summaryText: 'Esta es la descripción de la imagen adjunta.',
      htmlFormatContent: true,
      htmlFormatContentTitle: true,
    );

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'instant_channel',
      'Alertas Inmediatas',
      channelDescription: 'Notificaciones que aparecen al instante',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@drawable/ic_notification',
      styleInformation: bigPictureStyle,
      largeIcon:
          const DrawableResourceAndroidBitmap('@drawable/notification_image'),
    );

    await _plugin.show(
      0,
      '⚡ Notificación Inmediata',
      'Esta alerta se muestra en este preciso momento.',
      NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  static Future<void> schedule({
    required DateTime scheduledDate,
    String title = '⏰ Recordatorio Programado',
    String body = 'La notificación programada ha llegado.',
  }) async {
    const BigPictureStyleInformation bigPictureStyle =
        BigPictureStyleInformation(
      DrawableResourceAndroidBitmap('@drawable/notification_image'),
      largeIcon: DrawableResourceAndroidBitmap('@drawable/ic_notification'),
      contentTitle: '⏰ Recordatorio',
      summaryText: 'Tu recordatorio programado ha llegado.',
    );

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'scheduled_channel',
      'Recordatorios',
      channelDescription: 'Notificaciones programadas por el usuario',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_notification',
      styleInformation: bigPictureStyle,
      largeIcon:
          const DrawableResourceAndroidBitmap('@drawable/notification_image'),
    );

    final tzDate = tz.TZDateTime.from(scheduledDate, tz.local);
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tzDate,
      NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _onDrawerItemSelected(BuildContext context, String type) {
    Navigator.pop(context);
    if (type == 'instant') {
      NotificationService.showInstant();
      _showMessage('Notificación con imagen enviada ✅');
    } else if (type == 'scheduled') {
      _pickDateTimeAndSchedule(context);
    }
  }

  Future<void> _pickDateTimeAndSchedule(BuildContext context) async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now),
    );
    if (time == null || !context.mounted) return;

    final scheduled =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);

    if (scheduled.isBefore(now.add(const Duration(seconds: 5)))) {
      _showMessage('La fecha/hora debe ser al menos 5 segundos en el futuro');
      return;
    }

    await NotificationService.schedule(scheduledDate: scheduled);

    if (context.mounted) {
      final formatted =
          '${date.day}/${date.month} a las ${time.format(context)}';
      _showMessage('Programada para: $formatted ✅');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones Locales'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.blueAccent),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.notifications_active,
                      color: Colors.white, size: 40),
                  SizedBox(height: 8),
                  Text(
                    'Panel de Notificaciones',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.flash_on, color: Colors.orange),
              title: const Text('Notificación Inmediata'),
              subtitle: const Text('Con imagen personalizada'),
              onTap: () => _onDrawerItemSelected(context, 'instant'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.schedule, color: Colors.green),
              title: const Text('Notificación Programada'),
              subtitle: const Text('Elige fecha y hora'),
              onTap: () => _onDrawerItemSelected(context, 'scheduled'),
            ),
          ],
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.blueAccent,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.notifications,
                  size: 64, color: Colors.white),
            ),
            const SizedBox(height: 24),
            const Text(
              'Abre el menú ☰ para enviar notificaciones',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'Las notificaciones incluyen\nícono e imagen personalizados',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: HomeScreen(),
  ));
}