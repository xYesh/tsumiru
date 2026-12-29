// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../routes/router_config.dart';
import '../../../../../utils/extensions/custom_extensions.dart';
import '../../../../../widgets/server_image.dart';
import '../../../../history/data/reader_api_client.dart';
import '../../../../manga_book/domain/manga/manga_model.dart';
import '../../../../manga_book/presentation/manga_details/controller/manga_details_controller.dart';

/// One in-progress series from the reader-api ledger.
class ContinueReadingEntry {
  const ContinueReadingEntry({
    required this.mangaId,
    required this.chapterId,
    required this.page,
    required this.pages,
  });

  final int mangaId;
  final int chapterId;
  final int page;
  final int pages;
}

/// Recently read series whose latest chapter is unfinished (from reader-api).
final continueReadingProvider = FutureProvider<List<ContinueReadingEntry>>((
  ref,
) async {
  final base = ReaderApi.resolveBase();
  if (base == null) return const [];
  final json = await ReaderApi(base).getJson('/api/history', {'limit': '30'});
  final items = json?['items'];
  if (items is! List) return const [];
  final entries = <ContinueReadingEntry>[];
  for (final item in items) {
    if (item is! Map) continue;
    if (item['completed'] == true) continue;
    final page = (item['page'] as num?)?.toInt() ?? 0;
    if (page <= 0) continue;
    final mangaId = (item['mangaId'] as num?)?.toInt();
    final chapterId = (item['chapterId'] as num?)?.toInt();
    if (mangaId == null || chapterId == null) continue;
    entries.add(
      ContinueReadingEntry(
        mangaId: mangaId,
        chapterId: chapterId,
        page: page,
        pages: (item['pages'] as num?)?.toInt() ?? 0,
      ),
    );
  }
  return entries;
});

/// Horizontal "Continue reading" shelf shown at the top of the library.
class ContinueReadingShelf extends ConsumerWidget {
  const ContinueReadingShelf({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries =
        ref.watch(continueReadingProvider).value ??
        const <ContinueReadingEntry>[];
    if (entries.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
          child: Text(
            context.l10n.continueReading,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        SizedBox(
          height: 122,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            itemCount: entries.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) =>
                _ContinueReadingCard(entry: entries[index]),
          ),
        ),
      ],
    );
  }
}

class _ContinueReadingCard extends ConsumerWidget {
  const _ContinueReadingCard({required this.entry});

  final ContinueReadingEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final manga = ref.watch(mangaWithIdProvider(mangaId: entry.mangaId)).value;

    return SizedBox(
      width: 68,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => ReaderRoute(
          mangaId: entry.mangaId,
          chapterId: entry.chapterId,
        ).push(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (manga != null)
              ServerImage(
                imageUrl: manga.displayCoverUrl,
                fallbackImageUrl: manga.thumbnailUrl,
                coverVersion: manga.coverVersion,
                fallbackCoverVersion: manga.thumbnailUrlLastFetched,
                size: const Size(68, 92),
              )
            else
              const SizedBox(width: 68, height: 92),
            const SizedBox(height: 3),
            Text(
              manga?.title ?? '#${entry.mangaId}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
            if (entry.pages > 0)
              Text(
                '${entry.page}/${entry.pages}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
