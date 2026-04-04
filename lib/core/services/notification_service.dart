import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notification channel IDs
const _channelMain = 'evil_finance_main';
const _channelBudget = 'evil_finance_budget';
const _channelSavings = 'evil_finance_savings';
const _channelReminder = 'evil_finance_reminder';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  // ─── Initialization ────────────────────────────────────────────────────────

  static Future<void> init() async {
    if (kIsWeb) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _initialized = true;

    // Request Android 13+ POST_NOTIFICATIONS permission
    await requestPermissions();
  }

  static void _onNotificationTapped(NotificationResponse response) {
    debugPrint('[Notifications] Tapped: ${response.payload}');
    // Deep linking can be added here based on payload
  }

  /// Request notification permissions (Android 13+ / iOS).
  static Future<bool> requestPermissions() async {
    if (kIsWeb) return false;

    try {
      // Android 13+ (API 33)
      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        return granted ?? false;
      }

      // iOS
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (e) {
      debugPrint('[Notifications] requestPermissions error: $e');
    }
    return false;
  }

  // ─── Core show ─────────────────────────────────────────────────────────────

  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String channelId = _channelMain,
    String channelName = 'EvilFinance Alerts',
    Importance importance = Importance.high,
    Priority priority = Priority.high,
  }) async {
    if (kIsWeb || !_initialized) return;

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'Alertas de EvilFinance',
      importance: importance,
      priority: priority,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(body),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: payload,
    );
  }

  // ─── Specific notification types ───────────────────────────────────────────

  /// Test notification — verifies the system works end-to-end.
  static Future<void> showTestNotification() async {
    await showNotification(
      id: 9999,
      title: '🔥 EvilFinance — Sistema OK',
      body: 'Las notificaciones están funcionando correctamente.',
      payload: 'test',
    );
  }

  /// Budget alert — triggered when spending exceeds [thresholdPct]% of budget.
  static Future<void> showBudgetAlert({
    required String budgetName,
    required double spent,
    required double limit,
    required double thresholdPct,
  }) async {
    final pct = (spent / limit * 100).toStringAsFixed(0);
    await showNotification(
      id: budgetName.hashCode & 0x7FFFFFFF,
      title: '⚠️ Presupuesto: $budgetName',
      body: 'Has gastado el $pct% de tu presupuesto ($spent€ de $limit€).',
      payload: 'budget',
      channelId: _channelBudget,
      channelName: 'Alertas de Presupuesto',
    );
  }

  /// Savings goal alert — when a goal reaches a milestone.
  static Future<void> showSavingsAlert({
    required String goalName,
    required double current,
    required double target,
  }) async {
    final pct = (current / target * 100).toStringAsFixed(0);
    await showNotification(
      id: goalName.hashCode & 0x7FFFFFFF,
      title: '🎯 Objetivo: $goalName',
      body: 'Has alcanzado el $pct% de tu objetivo ($current€ de $target€). ¡Sigue así!',
      payload: 'savings',
      channelId: _channelSavings,
      channelName: 'Alertas de Ahorro',
    );
  }

  /// Reminder notification — for recurring transaction reminders.
  static Future<void> showReminderNotification({
    required String title,
    required String body,
    int id = 1000,
  }) async {
    await showNotification(
      id: id,
      title: '⏰ $title',
      body: body,
      payload: 'reminder',
      channelId: _channelReminder,
      channelName: 'Recordatorios',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
  }

  /// Monthly summary notification.
  static Future<void> showMonthlySummary({
    required double income,
    required double expenses,
  }) async {
    final savings = income - expenses;
    final sign = savings >= 0 ? '+' : '';
    await showNotification(
      id: 2000,
      title: '📊 Resumen mensual EvilFinance',
      body: 'Ingresos: ${income.toStringAsFixed(2)}€  |  '
          'Gastos: ${expenses.toStringAsFixed(2)}€  |  '
          'Balance: $sign${savings.toStringAsFixed(2)}€',
      payload: 'monthly_summary',
    );
  }

  // ─── Cancel ────────────────────────────────────────────────────────────────

  static Future<void> cancelNotification(int id) async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(id);
  }

  static Future<void> cancelAll() async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancelAll();
  }

  static bool get isInitialized => _initialized;
}
