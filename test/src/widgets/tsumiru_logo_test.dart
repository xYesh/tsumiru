// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumiru/src/widgets/custom_circular_progress_indicator.dart';
import 'package:tsumiru/src/widgets/tsumiru_logo.dart';

void main() {
  testWidgets('rebranded logo and loading indicator paint the badge image', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TsumiruLogo(size: 48),
              TsumiruShimmerIndicator(),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(TsumiruLogo), findsOneWidget);
    expect(find.byType(TsumiruShimmerIndicator), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(2));
  });
}
