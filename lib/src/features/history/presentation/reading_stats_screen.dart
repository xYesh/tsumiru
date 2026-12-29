// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../routes/router_config.dart';
import '../../../utils/extensions/custom_extensions.dart';
import '../../manga_book/presentation/manga_details/controller/manga_details_controller.dart';
import '../data/reader_api_client.dart';

/// Reading stats from our reader-api ledger (activity, streak, top series).
class ReadingStatsScreen extends HookConsumerWidget {
  const ReadingStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final statsFuture = useMemoized(() {
      final base = ReaderApi.resolveBase();
      if (base == null) return Future<Map<String, dynamic>?>.value(null);
      return ReaderApi(base).getJson('/api/stats');
    });
    final stats = useFuture(statsFuture);

    final Widget body;
    if (stats.connectionState == ConnectionState.waiting) {
      body = const Center(child: CircularProgressIndicator());
    } else if (stats.data == null) {
      body = Center(child: Text(l10n.errorOccurred));
    } else {
      body = _StatsView(stats: stats.data!);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.readingStats)),
      body: body,
    );
  }
}

class _StatsView extends StatelessWidget {
  const _StatsView({required this.stats});

  final Map<String, dynamic> stats;

  int _int(String key) => (stats[key] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final days = [
      for (final entry in (stats['byDay'] as List? ?? const []))
        if (entry is List && entry.length >= 2)
          (day: '${entry[0]}', count: (entry[1] as num?)?.toInt() ?? 0),
    ].reversed.toList();
    final top = [
      for (final entry in (stats['topMangas'] as List? ?? const []))
        if (entry is Map)
          (
            mangaId: (entry['mangaId'] as num).toInt(),
            chapters: (entry['chapters'] as num?)?.toInt() ?? 0,
          ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _StatCard(
              value: '${_int('chaptersTracked')}',
              label: l10n.chaptersRead,
            ),
            const SizedBox(width: 8),
            _StatCard(value: '${_int('mangasRead')}', label: l10n.seriesRead),
            const SizedBox(width: 8),
            _StatCard(value: '${_int('streakDays')}', label: l10n.dayStreak),
          ],
        ),
        const SizedBox(height: 24),
        Text(l10n.last30Days, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 140,
          child: days.isEmpty
              ? Center(child: Text(l10n.noHistoryFound))
              : _DayBars(days: days),
        ),
        const SizedBox(height: 24),
        Text(l10n.topSeries, style: Theme.of(context).textTheme.titleMedium),
        for (final entry in top)
          _TopSeriesTile(mangaId: entry.mangaId, chapters: entry.chapters),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            children: [
              Text(value, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayBars extends StatelessWidget {
  const _DayBars({required this.days});

  final List<({String day, int count})> days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxCount = days.fold<int>(0, (m, d) => d.count > m ? d.count : m);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Fixed-ish slot width so a single day doesn't become a full-width block.
        final slots = days.length < 14 ? 14 : days.length;
        final slotWidth = constraints.maxWidth / slots;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final day in days)
              SizedBox(
                width: slotWidth,
                child: Tooltip(
                  message: '${day.day}\n${day.count}',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Container(
                      height: maxCount == 0
                          ? 0
                          : (constraints.maxHeight * day.count / maxCount)
                                .clamp(2, constraints.maxHeight),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TopSeriesTile extends ConsumerWidget {
  const _TopSeriesTile({required this.mangaId, required this.chapters});

  final int mangaId;
  final int chapters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manga = ref.watch(mangaWithIdProvider(mangaId: mangaId));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Text('$chapters')),
      title: Text(manga.value?.title ?? '#$mangaId'),
      onTap: () => MangaRoute(mangaId: mangaId).push(context),
    );
  }
}
