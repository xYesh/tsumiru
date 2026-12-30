// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumiru/src/features/history/presentation/history_ledger_screen.dart';
import 'package:tsumiru/src/l10n/generated/app_localizations.dart';

Map<String, dynamic> _payload() => {
  'days': [
    {
      'date': '2026-12-29',
      'chapters': 54,
      'series': 2,
      'items': [
        {
          'mangaId': 216,
          'title': 'Reaper of the Drifting Moon',
          'thumbnailUrl': null,
          'thumbnailVersion': null,
          'chapters': 49,
          'chapterNumbers': [for (var i = 0; i < 49; i++) i],
          'lastAt': '2026-12-29T23:40:00',
        },
        {
          'mangaId': 1,
          'title': 'A Story About Treating a Female Knight',
          'thumbnailUrl': null,
          'thumbnailVersion': null,
          'chapters': 5,
          'chapterNumbers': [1, 2, 3, 4, 7],
          'lastAt': '2026-12-29T22:00:00',
        },
      ],
    },
  ],
};

void main() {
  testWidgets('ledger history renders day groups and chapter ranges', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        historyLedgerProvider.overrideWith((ref) async => _payload()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HistoryLedgerScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Reaper of the Drifting Moon'), findsOneWidget);
    expect(find.text('Ch. 0–48'), findsOneWidget);
    expect(find.text('A Story About Treating a Female Knight'), findsOneWidget);
    expect(find.text('Ch. 1–4, 7'), findsOneWidget);
    expect(find.text('54 ch · 2 series'), findsOneWidget);
  });
}
