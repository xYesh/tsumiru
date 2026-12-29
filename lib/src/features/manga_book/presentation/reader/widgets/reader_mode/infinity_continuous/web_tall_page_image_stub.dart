// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:flutter/widgets.dart';

/// Non-web stand-in for the browser strip slicer; the reader only builds this
/// on the web, where the real implementation lives in the `_web.dart` file.
class WebTallPageImage extends StatelessWidget {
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
  Widget build(BuildContext context) => fallback;
}

Future<({int width, int height})?> webPageIntrinsicSize(
  String url,
  Map<String, String>? headers,
) async => null;
