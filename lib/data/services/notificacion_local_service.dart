import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificacionLocalService {
  NotificacionLocalService._();

  static final NotificacionLocalService instance = NotificacionLocalService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _inicializado = false;

  Future<void> inicializar() async {
    if (_inicializado) return;
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(settings);
    _inicializado = true;
  }

  Future<void> mostrarNotificacionEnvio({
    required String codigoInmueble,
    required String destinatario,
  }) async {
    try {
      await inicializar();
      const androidDetails = AndroidNotificationDetails(
        'canal_envios_inventario',
        'Envíos de Inventario',
        channelDescription:
            'Notificaciones de confirmación de envío de inventarios por correo',
        importance: Importance.high,
        priority: Priority.high,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        'Inventario enviado correctamente',
        'El reporte del inmueble $codigoInmueble fue enviado a $destinatario.',
        details,
      );
    } catch (_) {
      // Si el dispositivo o emulador bloquea permisos de notificación, el flujo continúa sin interrumpirse
    }
  }
}
