import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NetworkConfigProvider extends ChangeNotifier {
  NetworkConfigProvider({required String defaultServerUrl})
    : _defaultServerUrl = defaultServerUrl,
      _serverUrl = defaultServerUrl;

  static const _serverUrlKey = 'server_url';

  final String _defaultServerUrl;
  String _serverUrl;
  bool _initialized = false;

  String get serverUrl => _serverUrl;
  bool get initialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_serverUrlKey);
    if (saved != null && saved.trim().isNotEmpty) {
      _serverUrl = saved.trim();
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> setLaptopLanIp(String ip, {int port = 3000}) async {
    final cleaned = ip.trim();
    if (cleaned.isEmpty) {
      return;
    }
    await setServerUrl('http://$cleaned:$port');
  }

  Future<void> setServerUrl(String url) async {
    final cleaned = url.trim();
    if (cleaned.isEmpty || cleaned == _serverUrl) {
      return;
    }

    _serverUrl = cleaned;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverUrlKey, _serverUrl);
    notifyListeners();
  }

  Future<void> resetToDefault() async {
    _serverUrl = _defaultServerUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_serverUrlKey);
    notifyListeners();
  }
}
