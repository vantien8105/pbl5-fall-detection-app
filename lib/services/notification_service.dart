class NotificationService {
  Future<void> showLocalNotification(String message) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
}
