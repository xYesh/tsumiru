// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../utils/extensions/custom_extensions.dart';
import '../../../utils/motion/reduce_motion.dart';
import '../../../widgets/server_image.dart';
import '../../browse_center/data/source_repository/source_repository.dart';
import '../../browse_center/domain/source/source_model.dart';
import '../../browse_center/presentation/source/controller/source_controller.dart';
import '../../library/presentation/library/controller/library_manga_list.dart';
import '../../manga_book/data/manga_book/manga_book_repository.dart';
import '../../manga_book/domain/manga/graphql/__generated__/fragment.graphql.dart';
import '../../manga_book/domain/manga/manga_model.dart';
import '../data/reader_api_client.dart';

/// Discover page — MangaDex popular / trending / latest, proxied by reader-api
/// (MangaDex's API refuses cross-origin requests from our hostname), with tag
/// filter chips and "add to library" via a search through the user's sources.
class DiscoverScreen extends HookConsumerWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final section = useState('popular');
    final selectedTags = useState<Set<String>>(<String>{});

    final tagsRequest = useMemoized(() {
      final base = ReaderApi.resolveBase();
      if (base == null) return Future<Map<String, dynamic>?>.value(null);
      return ReaderApi(base).getJson('/api/discover/tags');
    });
    final tagsResponse = useFuture(tagsRequest);
    final tags = <_DiscoverTag>[];
    for (final entry in (tagsResponse.data?['tags'] as List? ?? const [])) {
      if (entry is Map) {
        final tag = _DiscoverTag.fromJson(Map<String, dynamic>.from(entry));
        if (tag != null) tags.add(tag);
      }
    }

    final request = useMemoized(() {
      final base = ReaderApi.resolveBase();
      if (base == null) return Future<Map<String, dynamic>?>.value(null);
      return ReaderApi(base).getJson('/api/discover', {
        'section': section.value,
        'limit': '24',
        if (selectedTags.value.isNotEmpty)
          'tags': selectedTags.value.join(','),
      });
    }, [section.value, selectedTags.value]);
    final response = useFuture(request);

    final items = <_DiscoverItem>[];
    for (final entry in (response.data?['items'] as List? ?? const [])) {
      if (entry is Map) {
        final item = _DiscoverItem.fromJson(Map<String, dynamic>.from(entry));
        if (item != null) items.add(item);
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.discover)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'popular', label: Text(l10n.popular)),
                ButtonSegment(value: 'trending', label: Text(l10n.trending)),
                ButtonSegment(value: 'latest', label: Text(l10n.latest)),
              ],
              selected: {section.value},
              onSelectionChanged: (values) => section.value = values.first,
            ),
          ),
          if (tags.isNotEmpty)
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: tags.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final tag = tags[index];
                  return FilterChip(
                    label: Text(tag.name),
                    visualDensity: VisualDensity.compact,
                    labelStyle: Theme.of(context).textTheme.bodySmall,
                    selected: selectedTags.value.contains(tag.id),
                    onSelected: (value) {
                      final next = {...selectedTags.value};
                      if (value) {
                        next.add(tag.id);
                      } else {
                        next.remove(tag.id);
                      }
                      selectedTags.value = next;
                    },
                  );
                },
              ),
            ),
          Expanded(
            child: response.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                ? Center(child: Text(l10n.errorOccurred))
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 180,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.52,
                        ),
                    itemCount: items.length,
                    itemBuilder: (context, index) =>
                        _DiscoverCard(item: items[index]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DiscoverTag {
  const _DiscoverTag({required this.id, required this.name});

  final String id;
  final String name;

  static _DiscoverTag? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      return null;
    }
    return _DiscoverTag(id: id, name: name);
  }
}

class _DiscoverItem {
  const _DiscoverItem({
    required this.title,
    required this.coverUrl,
    required this.tags,
    required this.url,
  });

  final String title;
  final String? coverUrl;
  final List<String> tags;
  final String url;

  static _DiscoverItem? fromJson(Map<String, dynamic> json) {
    final title = json['title'];
    if (title is! String || title.isEmpty) return null;
    return _DiscoverItem(
      title: title,
      coverUrl: json['coverUrl'] is String ? json['coverUrl'] as String : null,
      tags: [
        for (final tag in (json['tags'] as List? ?? const []))
          if (tag is String) tag,
      ],
      url: '${json['url'] ?? ''}',
    );
  }
}

class _DiscoverCard extends StatelessWidget {
  const _DiscoverCard({required this.item});

  final _DiscoverItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Covers come back as reader-api paths (/api/cover?u=…): MangaDex's CDN
    // answers browser requests with a challenge page instead of the image.
    final apiBase = ReaderApi.resolveBase();
    final coverUrl = item.coverUrl == null
        ? null
        : (apiBase != null && item.coverUrl!.startsWith('/')
              ? apiBase.resolve(item.coverUrl!).toString()
              : item.coverUrl);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: item.url.isEmpty
          ? null
          : () => launchUrl(
              Uri.parse(item.url),
              mode: LaunchMode.externalApplication,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  coverUrl == null
                      ? Container(color: theme.colorScheme.surfaceContainerHighest)
                      : Image.network(
                          coverUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: Tooltip(
                        message: context.l10n.addToLibrary,
                        child: InkWell(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => _DiscoverAddDialog(title: item.title),
                            animationStyle: context.motionStyle,
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              FluentIcons.add_24_regular,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
          if (item.tags.isNotEmpty)
            Text(
              item.tags.take(2).join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _SourceHit {
  const _SourceHit({required this.source, required this.manga});

  final SourceDto source;
  final MangaDto manga;
}

/// Searches the user's installed sources for the Discover title and lets them
/// add a hit to the library.
class _DiscoverAddDialog extends HookConsumerWidget {
  const _DiscoverAddDialog({required this.title});

  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hits = useState<List<_SourceHit>?>(null);
    final busy = useState(false);

    useEffect(() {
      var cancelled = false;
      Future<void>(() async {
        final repo = ref.read(sourceRepositoryProvider);
        List<SourceDto> sources;
        try {
          sources =
              (await ref.read(sourceListProvider.future)) ??
              const <SourceDto>[];
        } catch (_) {
          sources = const <SourceDto>[];
        }
        sources = [for (final s in sources) if (!s.isHidden) s];
        final results = await Future.wait([
          for (final source in sources)
            () async {
              try {
                final page = await repo.fetchSourceManga(
                  sourceId: source.id,
                  sourceType: Enum$FetchSourceMangaType.SEARCH,
                  page: 1,
                  query: title,
                );
                return [
                  for (final manga in page?.mangas ?? const <MangaDto>[])
                    _SourceHit(source: source, manga: manga),
                ];
              } catch (_) {
                return <_SourceHit>[];
              }
            }(),
        ]);
        if (cancelled) return;
        hits.value = [for (final list in results) ...list];
      });
      return () => cancelled = true;
    }, [title]);

    Future<void> add(_SourceHit hit) async {
      if (busy.value) return;
      busy.value = true;
      try {
        await ref
            .read(mangaBookRepositoryProvider)
            .addMangasToLibrary([hit.manga.id]);
        ref.invalidate(libraryMangaListProvider);
        hits.value = [
          for (final h in hits.value ?? const <_SourceHit>[])
            h.manga.id == hit.manga.id
                ? _SourceHit(
                    source: h.source,
                    manga: h.manga.copyWith(
                      user: h.manga.user.copyWith(inLibrary: true),
                    ),
                  )
                : h,
        ];
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${hit.manga.title} · ${context.l10n.addToLibrary}'),
            ),
          );
        }
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        }
      } finally {
        busy.value = false;
      }
    }

    final currentHits = hits.value;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.addToLibrary,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(FluentIcons.dismiss_24_regular),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: currentHits == null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                          Flexible(child: Text(context.l10n.searchingSources)),
                        ],
                      ),
                    )
                  : currentHits.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(context.l10n.noSourceResults),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: currentHits.length,
                      itemBuilder: (context, index) {
                        final hit = currentHits[index];
                        final inLibrary = hit.manga.user.inLibrary;
                        return ListTile(
                          leading: SizedBox(
                            width: 44,
                            height: 58,
                            child: ServerImage(
                              imageUrl: hit.manga.displayCoverUrl,
                              fallbackImageUrl: hit.manga.thumbnailUrl,
                              coverVersion: hit.manga.coverVersion,
                              fallbackCoverVersion:
                                  hit.manga.thumbnailUrlLastFetched,
                              size: const Size(44, 58),
                            ),
                          ),
                          title: Text(
                            hit.manga.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            hit.source.displayName.isNotBlank
                                ? hit.source.displayName
                                : hit.source.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: inLibrary
                              ? const Icon(FluentIcons.checkmark_24_regular)
                              : FilledButton(
                                  onPressed: busy.value
                                      ? null
                                      : () => add(hit),
                                  child: Text(context.l10n.add),
                                ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
