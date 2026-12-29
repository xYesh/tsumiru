import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Client for our reader-api service — the fork's own reading ledger/stats.
///
/// The service is ours (not Suwayomi): `http://<host>:8089` on the LAN and
/// `https://<host>:13443` via the tailnet proxy, on the same host that serves
/// the web app.
class ReaderApi {
  const ReaderApi(this.base);

  final Uri base;

  /// Derives the API origin from the page URL (web only — `Uri.base` is the
  /// document URL there). Returns null outside the web build.
  static Uri? resolveBase() {
    if (!kIsWeb) return null;
    final page = Uri.base;
    if (page.host.isEmpty) return null;
    if (page.scheme == 'https') {
      return Uri(scheme: 'https', host: page.host, port: 13443);
    }
    return Uri(scheme: page.scheme, host: page.host, port: 8089);
  }

  Uri _path(String path, [Map<String, String>? query]) {
    final basePath = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    return base.replace(path: '$basePath$path', queryParameters: query);
  }

  Future<bool> postEvent({
    required String type,
    required int mangaId,
    required int chapterId,
    int page = 0,
    bool completed = false,
  }) async {
    try {
      final response = await http
          .post(
            _path('/api/events'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'type': type,
              'mangaId': mangaId,
              'chapterId': chapterId,
              'page': page,
              'completed': completed,
            }),
          )
          .timeout(const Duration(seconds: 5));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getJson(
    String path, [
    Map<String, String>? query,
  ]) async {
    try {
      final response = await http
          .get(_path(path, query))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> delete(String path) async {
    try {
      final response = await http
          .delete(_path(path))
          .timeout(const Duration(seconds: 5));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}

/// Fire-and-forget progress report to the reader-api ledger.
///
/// Suwayomi stays the source of truth for read state; this only feeds our own
/// history/stats, so failures are silently ignored (the service may not exist
/// in a dev environment).
Future<void> reportReaderApiProgress({
  required int mangaId,
  required int chapterId,
  required int page,
  required bool completed,
}) async {
  final base = ReaderApi.resolveBase();
  if (base == null) return;
  await ReaderApi(base).postEvent(
    type: completed ? 'complete' : 'progress',
    mangaId: mangaId,
    chapterId: chapterId,
    page: page,
    completed: completed,
  );
}
