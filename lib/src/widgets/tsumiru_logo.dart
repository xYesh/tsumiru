// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:material_ui/material_ui.dart';

import '../constants/gen/assets.gen.dart';

/// The app badge — shown on loading screens, about, onboarding, title bar etc.
///
/// The artwork is full-colour, so it is not tinted by the active theme: every
/// theme (and e-ink) shows the same badge.
class TsumiruLogo extends StatelessWidget {
  const TsumiruLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
        Assets.icons.darkIcon.path,
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
}
