// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'measure_size.dart';
import 'tall_page_image.dart';

/// A tall page the browser sliced into GPU-sized strips (see [_slicePage]).
class _SlicedPage {
  const _SlicedPage({
    required this.width,
    required this.height,
    required this.stripHeight,
    required this.strips,
  });

  final int width;
  final int height;
  final int stripHeight;
  final List<Uint8List> strips;

  int stripHeightAt(int index) =>
      math.min(stripHeight, height - index * stripHeight);
}

/// Web counterpart of [TallPageImage]: the browser's 2D canvas cuts a page
/// taller than the WebGL texture limit into strips, which are then shown as
/// ordinary images. A page that fits, or fails to slice, falls back to the
/// normal page widget.
class WebTallPageImage extends StatefulWidget {
  const WebTallPageImage({
    super.key,
    required this.cacheKey,
    required this.fetchUrl,
    required this.headers,
    required this.limit,
    required this.crossAxisExtent,
    required this.horizontal,
    required this.naturalSize,
    required this.placeholder,
    required this.onSize,
    required this.fallback,
  });

  final String cacheKey;
  final String fetchUrl;
  final Map<String, String>? headers;
  final int? limit;
  final double crossAxisExtent;
  final bool horizontal;
  final bool naturalSize;
  final Widget placeholder;
  final ValueChanged<Size> onSize;
  final Widget fallback;

  @override
  State<WebTallPageImage> createState() => _WebTallPageImageState();
}

class _WebTallPageImageState extends State<WebTallPageImage> {
  Future<_SlicedPage?>? _sliceFuture;
  String? _sliceKey;

  void _ensureSlice(double viewportHeight) {
    final key = [
      widget.cacheKey,
      viewportHeight.round(),
      widget.crossAxisExtent.round(),
      widget.horizontal,
      widget.naturalSize,
      widget.limit,
    ].join('|');
    if (_sliceKey == key) return;
    _sliceKey = key;
    _sliceFuture = _slicePage(
      url: widget.fetchUrl,
      headers: widget.headers,
      stripHeightFor: (width, height) {
        final source = ui.Size(width.toDouble(), height.toDouble());
        final displayWidth = tallPageDisplayWidth(
          source: source,
          crossAxisExtent: widget.crossAxisExtent,
          horizontal: widget.horizontal,
          naturalSize: widget.naturalSize,
        );
        return tallPageStripHeight(
          source: source,
          displayWidth: displayWidth,
          viewportHeight: viewportHeight,
          textureLimit: widget.limit,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    _ensureSlice(MediaQuery.sizeOf(context).height);
    return FutureBuilder<_SlicedPage?>(
      future: _sliceFuture,
      builder: (context, snapshot) {
        final sliced = snapshot.data;
        if (sliced == null) {
          if (snapshot.connectionState != ConnectionState.done) {
            return widget.placeholder;
          }
          return widget.fallback;
        }
        return _buildSliced(sliced);
      },
    );
  }

  Widget _buildSliced(_SlicedPage sliced) {
    final displayWidth = tallPageDisplayWidth(
      source: ui.Size(sliced.width.toDouble(), sliced.height.toDouble()),
      crossAxisExtent: widget.crossAxisExtent,
      horizontal: widget.horizontal,
      naturalSize: widget.naturalSize,
    );
    final column = SizedBox(
      width: displayWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < sliced.strips.length; i++)
            SizedBox(
              width: displayWidth,
              height: displayWidth * sliced.stripHeightAt(i) / sliced.width,
              child: Image.memory(
                sliced.strips[i],
                fit: BoxFit.fill,
                gaplessPlayback: true,
              ),
            ),
        ],
      ),
    );
    return Center(child: MeasureSize(onChange: widget.onSize, child: column));
  }
}

/// Intrinsic pixel size of a page without uploading it as a texture, so the
/// web reader can reserve its extent before it scrolls into view.
Future<({int width, int height})?> webPageIntrinsicSize(
  String url,
  Map<String, String>? headers,
) async {
  String? objectUrl;
  try {
    final init = web.RequestInit();
    if (headers != null && headers.isNotEmpty) {
      final requestHeaders = web.Headers();
      headers.forEach((name, value) => requestHeaders.set(name, value));
      init.headers = requestHeaders;
    }
    final response = await web.window.fetch(url.toJS, init).toDart;
    if (!response.ok) return null;
    final blob = await response.blob().toDart;
    objectUrl = web.URL.createObjectURL(blob);
    final image = web.HTMLImageElement()..src = objectUrl;
    await image.decode().toDart;
    final width = image.naturalWidth;
    final height = image.naturalHeight;
    if (width <= 0 || height <= 0) return null;
    return (width: width, height: height);
  } catch (_) {
    return null;
  } finally {
    if (objectUrl != null) web.URL.revokeObjectURL(objectUrl);
  }
}

/// Fetches the page and cuts it into strips when it is taller than the space
/// Flutter's web renderer can upload as one texture. Returns null when the
/// page fits or the browser cannot read it.
Future<_SlicedPage?> _slicePage({
  required String url,
  required Map<String, String>? headers,
  required int? Function(int width, int height) stripHeightFor,
}) async {
  String? objectUrl;
  try {
    final init = web.RequestInit();
    if (headers != null && headers.isNotEmpty) {
      final requestHeaders = web.Headers();
      headers.forEach((name, value) => requestHeaders.set(name, value));
      init.headers = requestHeaders;
    }
    final response = await web.window.fetch(url.toJS, init).toDart;
    if (!response.ok) return null;
    final blob = await response.blob().toDart;
    objectUrl = web.URL.createObjectURL(blob);
    final image = web.HTMLImageElement()..src = objectUrl;
    await image.decode().toDart;
    final width = image.naturalWidth;
    final height = image.naturalHeight;
    if (width <= 0 || height <= 0) return null;
    final stripHeight = stripHeightFor(width, height);
    if (stripHeight == null || stripHeight <= 0 || height <= stripHeight) {
      return null;
    }
    final count = (height / stripHeight).ceil();
    // Even strips avoid a thin last strip, like tallPageStripHeight does.
    final evenHeight = (height / count).ceil();
    final canvas = web.HTMLCanvasElement()
      ..width = width
      ..height = evenHeight;
    final context = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (context == null) return null;
    final strips = <Uint8List>[];
    for (var i = 0; i < count; i++) {
      final top = i * evenHeight;
      final stripRows = math.min(evenHeight, height - top);
      context.clearRect(0, 0, width.toDouble(), stripRows.toDouble());
      context.drawImage(image, 0, top, width, stripRows, 0, 0, width, stripRows);
      final stripBlob = await _canvasBlob(canvas);
      if (stripBlob == null) return null;
      final buffer = (await stripBlob.arrayBuffer().toDart).toDart;
      strips.add(buffer.asUint8List());
    }
    return _SlicedPage(
      width: width,
      height: height,
      stripHeight: evenHeight,
      strips: strips,
    );
  } catch (_) {
    return null;
  } finally {
    if (objectUrl != null) web.URL.revokeObjectURL(objectUrl);
  }
}

Future<web.Blob?> _canvasBlob(web.HTMLCanvasElement canvas) {
  final completer = Completer<web.Blob?>();
  canvas.toBlob(
    ((web.Blob? blob) => completer.complete(blob)).toJS,
    'image/webp',
    0.92.toJS,
  );
  return completer.future;
}
