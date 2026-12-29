// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'web_texture_limit_stub.dart'
    if (dart.library.js_interop) 'web_texture_limit_web.dart' as impl;

/// Highest image dimension the browser's WebGL can hold as one texture.
///
/// Flutter's web renderer draws every image as a WebGL texture. Pages taller
/// than this limit fail to upload and show as broken images, so the reader
/// slices them instead. Returns null when the browser cannot answer.
int? webTextureLimit() => impl.webTextureLimit();
