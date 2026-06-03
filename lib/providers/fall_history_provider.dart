import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/server_fall_history_item.dart';
import '../services/api_service.dart';

class FallHistoryProvider extends ChangeNotifier {
  FallHistoryProvider({required String serverUrl})
    : _serverUrl = serverUrl,
      _apiService = ApiService(serverUrl: serverUrl);

  static const _cacheKey = 'fall_history_cache_v1';
  static const _cacheSavedAtKey = 'fall_history_cache_saved_at_v1';

  String _serverUrl;
  ApiService _apiService;
  List<ServerFallHistoryItem> _items = const [];
  bool _refreshQueued = false;
  bool _initialized = false;
  bool _loading = false;
  String? _error;
  DateTime? _lastFetchAt;

  List<ServerFallHistoryItem> get items => _items;
  bool get initialized => _initialized;
  bool get isLoading => _loading;
  String? get error => _error;

  Future<void> initialize() async {
    if (_initialized) {
      await refresh();
      return;
    }

    await _loadCache();
    _initialized = true;
    notifyListeners();

    await refresh();
  }

  void updateServerUrl(String serverUrl) {
    final cleaned = serverUrl.trim();
    if (cleaned.isEmpty || cleaned == _serverUrl) {
      return;
    }

    _serverUrl = cleaned;
    _apiService = ApiService(serverUrl: _serverUrl);
    _queueRefresh(force: true);
  }

  void _queueRefresh({bool force = false}) {
    if (_refreshQueued) {
      return;
    }

    _refreshQueued = true;
    Future<void>.microtask(() async {
      _refreshQueued = false;
      await refresh(force: force);
    });
  }

  Future<void> refresh({bool force = false, int limit = 50}) async {
    if (_loading) {
      return;
    }

    if (!force && _lastFetchAt != null) {
      final elapsed = DateTime.now().difference(_lastFetchAt!);
      if (elapsed.inSeconds < 8) {
        return;
      }
    }

    _loading = true;
    notifyListeners();

    try {
      final rows = await _apiService.getFallHistory(limit: limit);
      _items = rows
          .map(ServerFallHistoryItem.fromServerJson)
          .toList(growable: false);
      _error = null;
      _lastFetchAt = DateTime.now();
      await _saveCache();
    } catch (e) {
      _error = 'Unable to refresh history: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      final savedAt = prefs.getString(_cacheSavedAtKey);
      if (savedAt != null) {
        _lastFetchAt = DateTime.tryParse(savedAt);
      }

      if (raw == null || raw.trim().isEmpty) {
        return;
      }

      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return;
      }

      _items = decoded
          .whereType<Map>()
          .map(
            (entry) => ServerFallHistoryItem.fromCacheJson(
              Map<String, dynamic>.from(entry),
            ),
          )
          .toList(growable: false);
    } catch (_) {
      _items = const [];
    }
  }

  Future<void> _saveCache() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = _items
        .map((entry) => entry.toCacheJson())
        .toList(growable: false);
    await prefs.setString(_cacheKey, jsonEncode(payload));
    await prefs.setString(_cacheSavedAtKey, DateTime.now().toIso8601String());
  }
}
