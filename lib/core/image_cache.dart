import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Lightweight memory + disk image cache tailored for Griyasoft signed URLs.
/// Strips expiring `signature` & `expires` query params from the cache key so
/// Laravel temporary signed URLs for the same private photo hit the cache every time.
class AppImageCache {
  AppImageCache._();
  static final AppImageCache instance = AppImageCache._();

  static const int _maxMemEntries = 48;
  static const int _maxDiskFiles = 80;
  static const int _maxDiskBytes = 35 * 1024 * 1024; // 35 MB

  final Map<String, Uint8List> _memory = {};
  final Map<String, Future<Uint8List?>> _inFlight = {};
  Directory? _cacheDir;
  bool _evicting = false;

  String _cacheKey(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return sha256.convert(utf8.encode(url)).toString();

    final cleanQuery = Map<String, String>.from(uri.queryParameters)
      ..remove('signature')
      ..remove('expires');
    final normalized = uri.replace(queryParameters: cleanQuery.isEmpty ? null : cleanQuery).toString();
    return sha256.convert(utf8.encode(normalized)).toString();
  }

  Future<Directory?> _getDir() async {
    if (kIsWeb) return null;
    if (_cacheDir != null) return _cacheDir;
    try {
      final tmp = await getTemporaryDirectory();
      final dir = Directory('${tmp.path}/gs_img_cache');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _cacheDir = dir;
      return dir;
    } catch (_) {
      return null;
    }
  }

  Uint8List? getMemory(String url) {
    final key = _cacheKey(url);
    final bytes = _memory.remove(key);
    if (bytes != null) {
      // Refresh LRU position.
      _memory[key] = bytes;
    }
    return bytes;
  }

  void _putMemory(String key, Uint8List bytes) {
    if (bytes.length > 6 * 1024 * 1024) return;
    _memory.remove(key);
    _memory[key] = bytes;
    while (_memory.length > _maxMemEntries) {
      _memory.remove(_memory.keys.first);
    }
  }

  Future<Uint8List?> fetch(String url) async {
    if (url.trim().isEmpty) return null;
    final key = _cacheKey(url);

    final mem = _memory[key];
    if (mem != null) return mem;

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = _loadAndStore(key, url);
    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(key);
    }
  }

  Future<Uint8List?> _loadAndStore(String key, String url) async {
    final dir = await _getDir();
    final file = dir != null ? File('${dir.path}/$key.img') : null;

    if (file != null) {
      try {
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          if (bytes.isNotEmpty) {
            _putMemory(key, bytes);
            return bytes;
          }
        }
      } catch (_) {}
    }

    try {
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      if (res.statusCode >= 200 && res.statusCode < 300 && res.bodyBytes.isNotEmpty) {
        final bytes = res.bodyBytes;
        _putMemory(key, bytes);
        if (file != null) {
          try {
            await file.writeAsBytes(bytes, flush: true);
            _evictIfNeeded(dir!);
          } catch (_) {}
        }
        return bytes;
      }
    } catch (_) {}

    return null;
  }

  Future<void> _evictIfNeeded(Directory dir) async {
    if (_evicting) return;
    _evicting = true;
    try {
      final entries = <FileStat, File>{};
      var totalBytes = 0;
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.endsWith('.img')) {
          final st = await entity.stat();
          entries[st] = entity;
          totalBytes += st.size;
        }
      }
      if (entries.length <= _maxDiskFiles && totalBytes <= _maxDiskBytes) return;

      final sorted = entries.entries.toList()
        ..sort((a, b) => a.key.modified.compareTo(b.key.modified));

      var remainingFiles = sorted.length;
      for (final e in sorted) {
        if (remainingFiles <= _maxDiskFiles && totalBytes <= _maxDiskBytes) break;
        try {
          await e.value.delete();
          totalBytes -= e.key.size;
          remainingFiles--;
        } catch (_) {}
      }
    } catch (_) {
    } finally {
      _evicting = false;
    }
  }

  Future<void> clear() async {
    _memory.clear();
    final dir = await _getDir();
    if (dir != null) {
      try {
        await dir.delete(recursive: true);
        _cacheDir = null;
      } catch (_) {}
    }
  }
}

/// Drop-in cached network image widget replacing raw `Image.network`.
class AppCachedImage extends StatefulWidget {
  const AppCachedImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.placeholder,
    this.errorWidget,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? cacheWidth;
  final Widget? placeholder;
  final Widget? errorWidget;

  @override
  State<AppCachedImage> createState() => _AppCachedImageState();
}

class _AppCachedImageState extends State<AppCachedImage> {
  Uint8List? _bytes;
  bool _failed = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AppCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _load();
    }
  }

  void _load() {
    final url = widget.url.trim();
    if (url.isEmpty) {
      _bytes = null;
      _loading = false;
      _failed = true;
      return;
    }

    if (kIsWeb) {
      _bytes = null;
      _loading = false;
      _failed = false;
      return;
    }

    final cached = AppImageCache.instance.getMemory(url);
    if (cached != null) {
      _bytes = cached;
      _loading = false;
      _failed = false;
      return;
    }

    _bytes = null;
    _loading = true;
    _failed = false;
    AppImageCache.instance.fetch(url).then((data) {
      if (!mounted || widget.url.trim() != url) return;
      setState(() {
        _bytes = data;
        _loading = false;
        _failed = data == null || data.isEmpty;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Image.network(
        widget.url,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        cacheWidth: widget.cacheWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => widget.errorWidget ?? const SizedBox.shrink(),
      );
    }

    if (_bytes != null) {
      return Image.memory(
        _bytes!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        cacheWidth: widget.cacheWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => widget.errorWidget ?? const SizedBox.shrink(),
      );
    }

    if (_loading) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: widget.placeholder ??
            const ColoredBox(
              color: Color(0xFFF1F5F9),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
      );
    }

    if (_failed) {
      return widget.errorWidget ?? const SizedBox.shrink();
    }

    return const SizedBox.shrink();
  }
}
