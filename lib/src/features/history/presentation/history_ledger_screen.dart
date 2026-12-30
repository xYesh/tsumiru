// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../routes/router_config.dart';
import '../../../utils/extensions/custom_extensions.dart';
import '../../../utils/misc/toast/toast.dart';
import '../../../widgets/server_image.dart';
import '../../manga_book/data/manga_book/manga_book_repository.dart';
import '../../manga_book/domain/chapter_batch/chapter_batch_model.dart';
import '../../manga_book/presentation/updates/widgets/updates_row_actions.dart';
import '../data/reader_api_client.dart';
import 'history_screen.dart';

/// History from our own reader-api ledger, grouped by day: each day lists the
/// series read that day with the chapters touched (e.g. `Ch. 0–48`).
final historyLedgerProvider = FutureProvider.autoDispose<Map<String, dynamic>?>(
  (ref) async {
    final base = ReaderApi.resolveBase();
    if (base == null) return null;
    return ReaderApi(base).getJson('/api/history/days', {'limit': '90'});
  },
);

class HistoryLedgerScreen extends ConsumerWidget {
  const HistoryLedgerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(historyLedgerProvider);
    final days = _parseDays(async.value);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.history),
        actions: [
          IconButton(
            onPressed: () => const ReadingStatsRoute().push(context),
            icon: const Icon(FluentIcons.data_bar_vertical_24_regular),
            tooltip: l10n.readingStats,
          ),
          PopupMenuButton<String>(
            tooltip: l10n.clearHistory,
            icon: const Icon(FluentIcons.more_vertical_24_regular),
            onSelected: (value) async {
              if (value != 'clearHistory') return;
              await clearReadingHistory(context, ref);
              ref.invalidate(historyLedgerProvider);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'clearHistory',
                child: Text(context.l10n.clearHistory),
              ),
            ],
          ),
          IconButton(
            onPressed: () => ref.invalidate(historyLedgerProvider),
            icon: const Icon(FluentIcons.arrow_clockwise_24_regular),
          ),
        ],
      ),
      body: async.when(
        data: (data) {
          if (data == null) {
            return Center(child: Text(l10n.errorOccurred));
          }
          if (days.isEmpty) return const HistoryEmptyState();
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(historyLedgerProvider),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: days.length,
              itemBuilder: (context, index) => _DayGroup(day: days[index]),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.errorOccurred)),
      ),
    );
  }
}

class _LedgerDay {
  const _LedgerDay({
    required this.date,
    required this.chapters,
    required this.items,
  });

  final String date;
  final int chapters;
  final List<_LedgerItem> items;
}

class _LedgerItem {
  const _LedgerItem({
    required this.mangaId,
    required this.title,
    required this.thumbnailUrl,
    required this.thumbnailVersion,
    required this.chapters,
    required this.numbers,
  });

  final int mangaId;
  final String? title;
  final String? thumbnailUrl;
  final String? thumbnailVersion;
  final int chapters;
  final List<num> numbers;
}

List<_LedgerDay> _parseDays(Map<String, dynamic>? payload) {
  final result = <_LedgerDay>[];
  final rawDays = payload?['days'];
  if (rawDays is! List) return result;
  for (final rawDay in rawDays) {
    if (rawDay is! Map) continue;
    final date = rawDay['date'];
    if (date is! String) continue;
    final items = <_LedgerItem>[];
    for (final rawItem in (rawDay['items'] as List? ?? const [])) {
      if (rawItem is! Map) continue;
      final mangaId = rawItem['mangaId'];
      if (mangaId is! num) continue;
      items.add(
        _LedgerItem(
          mangaId: mangaId.toInt(),
          title: rawItem['title'] is String ? rawItem['title'] as String : null,
          thumbnailUrl: rawItem['thumbnailUrl'] is String
              ? rawItem['thumbnailUrl'] as String
              : null,
          thumbnailVersion: rawItem['thumbnailVersion'] is String
              ? rawItem['thumbnailVersion'] as String
              : null,
          chapters: (rawItem['chapters'] as num?)?.toInt() ?? 0,
          numbers: [
            for (final n in (rawItem['chapterNumbers'] as List? ?? const []))
              if (n is num) n,
          ],
        ),
      );
    }
    result.add(
      _LedgerDay(
        date: date,
        chapters: (rawDay['chapters'] as num?)?.toInt() ?? 0,
        items: items,
      ),
    );
  }
  return result;
}

String _fmtChapterNumber(num n) =>
    n == n.roundToDouble() ? n.toInt().toString() : '$n';

/// [0,1,2,3,7] -> `0–3, 7`.
String _fmtChapterRanges(List<num> numbers) {
  if (numbers.isEmpty) return '';
  final sorted = [...numbers]..sort();
  final parts = <String>[];
  var start = sorted.first;
  var prev = sorted.first;
  void flush() {
    parts.add(
      start == prev
          ? _fmtChapterNumber(start)
          : '${_fmtChapterNumber(start)}–${_fmtChapterNumber(prev)}',
    );
  }

  for (final n in sorted.skip(1)) {
    if ((n - prev - 1).abs() < 1e-6) {
      prev = n;
      continue;
    }
    flush();
    start = prev = n;
  }
  flush();
  return parts.join(', ');
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({required this.day});

  final _LedgerDay day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final parsed = DateTime.tryParse(day.date);
    final label = parsed?.dateGroupString(context) ?? day.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
          child: Row(
            children: [
              Text(label, style: theme.textTheme.titleSmall),
              const SizedBox(width: 8),
              Text(
                '${day.chapters} ch · ${day.items.length} series',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
        for (final item in day.items) _LedgerItemTile(item: item),
      ],
    );
  }
}

class _LedgerItemTile extends ConsumerWidget {
  const _LedgerItemTile({required this.item});

  final _LedgerItem item;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final toast = ref.read(toastProvider);
    final result = await AsyncValue.guard(() async {
      final chapters = await loadSeriesChapters(ref, item.mangaId);
      final ids = <int>{
        for (final chapter in chapters ?? const []) chapter.id,
      }.toList();
      if (ids.isNotEmpty) {
        await ref
            .read(mangaBookRepositoryProvider)
            .modifyBulkChapters(
              ChapterBatch(
                ids: ids,
                patch: ChapterChange(isRead: false, lastPageRead: 0),
              ),
            );
      }
      final base = ReaderApi.resolveBase();
      if (base != null) {
        await ReaderApi(base).delete('/api/history/${item.mangaId}');
      }
    });
    if (!context.mounted) return;
    result.showToastOnError(toast);
    ref.invalidate(historyLedgerProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = _fmtChapterRanges(item.numbers);
    final cover = item.thumbnailUrl;
    return ListTile(
      leading: SizedBox(
        width: 40,
        height: 56,
        child: cover == null
            ? Icon(
                FluentIcons.book_24_regular,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              )
            : ServerImage(
                imageUrl: cover,
                coverVersion: item.thumbnailVersion,
                size: const Size(40, 56),
              ),
      ),
      title: Text(
        item.title ?? 'Manga #${item.mangaId}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        range.isNotEmpty
            ? 'Ch. $range'
            : '${item.chapters} chapter${item.chapters == 1 ? '' : 's'}',
      ),
      onTap: () => MangaRoute(mangaId: item.mangaId).push(context),
      trailing: PopupMenuButton<String>(
        icon: const Icon(FluentIcons.more_vertical_24_regular, size: 20),
        onSelected: (value) {
          if (value == 'remove') _remove(context, ref);
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'remove',
            child: Text(context.l10n.removeFromHistory),
          ),
        ],
      ),
    );
  }
}
