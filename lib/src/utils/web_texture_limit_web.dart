// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

int? webTextureLimit() {
  try {
    final canvas = web.HTMLCanvasElement();
    final context = canvas.getContext('webgl2') ?? canvas.getContext('webgl');
    if (context == null) return null;
    final JSAny? value;
    if (context.isA<web.WebGL2RenderingContext>()) {
      value = (context as web.WebGL2RenderingContext).getParameter(
        web.WebGL2RenderingContext.MAX_TEXTURE_SIZE,
      );
    } else if (context.isA<web.WebGLRenderingContext>()) {
      value = (context as web.WebGLRenderingContext).getParameter(
        web.WebGLRenderingContext.MAX_TEXTURE_SIZE,
      );
    } else {
      return null;
    }
    final limit = (value as JSNumber?)?.toDartInt ?? 0;
    return limit > 0 ? limit : null;
  } catch (_) {
    return null;
  }
}
