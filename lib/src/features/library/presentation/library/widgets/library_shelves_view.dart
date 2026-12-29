// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../routes/router_config.dart';
import '../../../../../utils/extensions/custom_extensions.dart';
import '../../../../../utils/misc/toast/toast.dart';
import '../../../../../utils/motion/reduce_motion.dart';
import '../../../../../widgets/server_image.dart';
import '../../../../manga_book/data/manga_book/manga_book_repository.dart';
import '../../../../manga_book/domain/manga/manga_model.dart';
import '../../../data/default_category.dart';
import '../../../domain/category/category_model.dart';
import '../../category/controller/edit_category_controller.dart';
import '../../category/widgets/edit_category_dialog.dart';
import '../category_manga_list.dart';
import '../controller/library_controller.dart';
import '../controller/library_manga_list.dart';
import 'continue_reading_shelf.dart';
import 'library_manga_cover_menu.dart';

/// Home page "shelves" layout: Continue reading first, then one horizontal
/// shelf per library category (a "list"), each with its own header menu
/// (add books, rename, move, delete) plus a create-list button.
class LibraryShelvesScreen extends ConsumerWidget {
  const LibraryShelvesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoryControllerProvider);
    final defaultId = ref.watch(settledDefaultCategoryIdProvider);
    final all = categoriesAsync.value ?? const <CategoryDto>[];
    final lists = defaultId == null
        ? const <CategoryDto>[]
        : all.where((c) => c.id != defaultId && !c.isHidden).toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final library =
        ref.watch(libraryMangaListProvider).value ?? const <MangaDto>[];
    final smartShelves = smartShelvesFor(context, library);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.library),
        actions: [
          IconButton(
            tooltip: context.l10n.newList,
            icon: const Icon(FluentIcons.add_24_regular),
            onPressed: () => _showCreateListDialog(context, ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(categoryControllerProvider);
          ref.invalidate(libraryMangaListProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const ContinueReadingShelf(),
            if (categoriesAsync.isLoading && all.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (lists.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 4),
                  child: Text(
                    context.l10n.noCategoriesFound,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              for (var i = 0; i < lists.length; i++)
                LibraryListShelf(
                  key: ValueKey(lists[i].id),
                  category: lists[i],
                  previousOrder: i > 0 ? lists[i - 1].order : null,
                  nextOrder: i + 1 < lists.length ? lists[i + 1].order : null,
                ),
              for (final shelf in smartShelves)
                _AutoShelf(title: shelf.title, mangas: shelf.mangas),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => _showCreateListDialog(context, ref),
                      icon: const Icon(FluentIcons.add_24_regular, size: 18),
                      label: Text(context.l10n.newList),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(
                              title: Text(context.l10n.allSeries),
                            ),
                            body: const CategoryMangaList(
                              categoryId: kAllCategoryId,
                            ),
                          ),
                        ),
                      ),
                      child: Text(context.l10n.allSeries),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> _showCreateListDialog(BuildContext context, WidgetRef ref) {
  final controller = ref.read(categoryControllerProvider.notifier);
  return showDialog<void>(
    context: context,
    builder: (_) => EditCategoryDialog(
      createCategory: (category) => controller.createCategory(category),
    ),
    animationStyle: context.motionStyle,
  );
}

/// One horizontal shelf for a single list (library category).
class LibraryListShelf extends ConsumerWidget {
  const LibraryListShelf({
    super.key,
    required this.category,
    this.previousOrder,
    this.nextOrder,
  });

  final CategoryDto category;
  final int? previousOrder;
  final int? nextOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mangas =
        ref.watch(categoryMangaListProvider(category.id)).value ??
        const <MangaDto>[];
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    void refresh() {
      ref.invalidate(libraryMangaListProvider);
      ref.invalidate(categoryControllerProvider);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 2, 0),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: Text(category.name)),
                        body: CategoryMangaList(categoryId: category.id),
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            category.name,
                            style: theme.textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${mangas.length}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: '',
                padding: EdgeInsets.zero,
                iconSize: 20,
                icon: const Icon(FluentIcons.more_vertical_24_regular),
                onSelected: (action) => _onMenu(context, ref, action, refresh),
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'addBooks',
                    child: Text(context.l10n.addBooks),
                  ),
                  PopupMenuItem<String>(
                    value: 'rename',
                    child: Text(context.l10n.editCategory),
                  ),
                  if (previousOrder != null)
                    PopupMenuItem<String>(
                      value: 'up',
                      child: Text(context.l10n.moveUp),
                    ),
                  if (nextOrder != null)
                    PopupMenuItem<String>(
                      value: 'down',
                      child: Text(context.l10n.moveDown),
                    ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text(context.l10n.deleteList),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (mangas.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Text(
              context.l10n.listEmptyHint,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          )
        else
          SizedBox(
            height: 140,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              itemCount: mangas.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) =>
                  _ShelfCard(manga: mangas[index], category: category),
            ),
          ),
      ],
    );
  }

  Future<void> _onMenu(
    BuildContext context,
    WidgetRef ref,
    String action,
    VoidCallback refresh,
  ) async {
    final controller = ref.read(categoryControllerProvider.notifier);
    switch (action) {
      case 'addBooks':
        await showDialog<void>(
          context: context,
          builder: (_) => _AddBooksToListDialog(category: category),
          animationStyle: context.motionStyle,
        );
      case 'rename':
        await showDialog<void>(
          context: context,
          builder: (_) => EditCategoryDialog(
            category: category,
            editCategory: (update) =>
                controller.editCategory(category.id, update),
          ),
          animationStyle: context.motionStyle,
        );
      case 'up':
        await controller.reorderCategory(category.id, previousOrder!);
      case 'down':
        await controller.reorderCategory(category.id, nextOrder!);
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(dialogContext.l10n.deleteList),
            content: Text(dialogContext.l10n.deleteListConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(dialogContext.l10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(dialogContext.l10n.remove),
              ),
            ],
          ),
          animationStyle: context.motionStyle,
        );
        if (confirmed == true) {
          await controller.deleteCategory(category.id);
        }
    }
    refresh();
  }
}

class _ShelfCard extends ConsumerWidget {
  const _ShelfCard({required this.manga, this.category});

  final MangaDto manga;
  final CategoryDto? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open() => MangaRoute(
      mangaId: manga.id,
      categoryId: category?.id ?? kAllCategoryId,
    ).push(context);
    return SizedBox(
      width: 80,
      child: Builder(
        builder: (context) => GestureDetector(
          onLongPressStart: (details) => showLibraryMangaCoverMenu(
            context: context,
            ref: ref,
            point: details.globalPosition,
            manga: manga,
            onOpen: open,
            refresh: () => ref.invalidate(libraryMangaListProvider),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: open,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ServerImage(
                  imageUrl: manga.displayCoverUrl,
                  fallbackImageUrl: manga.thumbnailUrl,
                  coverVersion: manga.coverVersion,
                  fallbackCoverVersion: manga.thumbnailUrlLastFetched,
                  size: const Size(80, 104),
                ),
                const SizedBox(height: 3),
                Text(
                  manga.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pick which library series belong to a list (checks = in the category).
class _AddBooksToListDialog extends HookConsumerWidget {
  const _AddBooksToListDialog({required this.category});

  final CategoryDto category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library =
        ref.watch(libraryMangaListProvider).value ?? const <MangaDto>[];
    final query = useState('');
    final initial = useMemoized<Set<int>>(
      () => {
        for (final m in library)
          if (m.categories.nodes.any((c) => c.id == category.id)) m.id,
      },
      [library.length, category.id],
    );
    final selected = useState<Set<int>>({...initial});
    useEffect(() {
      selected.value = {...initial};
      return null;
    }, [initial]);

    final needle = query.value.trim().toLowerCase();
    final filtered = needle.isEmpty
        ? library
        : library
              .where((m) => m.title.toLowerCase().contains(needle))
              .toList();

    Future<void> apply() async {
      final toAdd = <int>[];
      final toRemove = <int>[];
      for (final m in library) {
        final was = initial.contains(m.id);
        final now = selected.value.contains(m.id);
        if (now == was) continue;
        if (now) {
          toAdd.add(m.id);
        } else {
          toRemove.add(m.id);
        }
      }
      if (toAdd.isEmpty && toRemove.isEmpty) {
        if (context.mounted) Navigator.pop(context);
        return;
      }
      final toast = ref.read(toastProvider);
      final repo = ref.read(mangaBookRepositoryProvider);
      try {
        if (toAdd.isNotEmpty) {
          await repo.updateMangasCategories(toAdd, addTo: [category.id]);
        }
        if (toRemove.isNotEmpty) {
          await repo.updateMangasCategories(toRemove, removeFrom: [category.id]);
        }
      } catch (e) {
        toast?.showError(e.toString());
        return;
      }
      ref.invalidate(libraryMangaListProvider);
      if (context.mounted) Navigator.pop(context);
    }

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                '${context.l10n.addBooks} · ${category.name}',
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: InputDecoration(
                  hintText: context.l10n.search,
                  prefixIcon: const Icon(FluentIcons.search_24_regular),
                  isDense: true,
                ),
                onChanged: (value) => query.value = value,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: library.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final manga = filtered[index];
                        final checked = selected.value.contains(manga.id);
                        return CheckboxListTile(
                          value: checked,
                          dense: true,
                          title: Text(
                            manga.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onChanged: (value) {
                            final next = {...selected.value};
                            if (value == true) {
                              next.add(manga.id);
                            } else {
                              next.remove(manga.id);
                            }
                            selected.value = next;
                          },
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.l10n.cancel),
                  ),
                  FilledButton(
                    onPressed: apply,
                    child: Text(context.l10n.save),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One computed "smart" shelf (not a user list): title + the series to show.
class SmartShelfData {
  const SmartShelfData({required this.title, required this.mangas});

  final String title;
  final List<MangaDto> mangas;
}

/// Suwayomi timestamps are epoch seconds as strings; MangaDex upload dates
/// come through as epoch milliseconds.
int? _epochSeconds(String? raw) {
  final value = int.tryParse(raw ?? '');
  if (value == null || value <= 0) return null;
  return value > 100000000000 ? value ~/ 1000 : value;
}

/// Auto shelves computed from the library list: updated this week, unread,
/// paused (started, 30+ days idle, chapters left) and top rated unread.
List<SmartShelfData> smartShelvesFor(
  BuildContext context,
  List<MangaDto> library,
) {
  if (library.isEmpty) return const [];
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  const week = 7 * 24 * 3600;
  const thirtyDays = 30 * 24 * 3600;

  int uploadEpoch(MangaDto m) =>
      _epochSeconds(m.latestUploadedChapter?.uploadDate) ?? 0;
  int lastReadEpoch(MangaDto m) =>
      _epochSeconds(m.user.lastReadChapter?.user.lastReadAt) ?? 0;

  List<MangaDto> sorted(
    Iterable<MangaDto> items,
    int Function(MangaDto, MangaDto) compare,
  ) => items.toList()..sort(compare);

  List<MangaDto> cap(List<MangaDto> list) =>
      list.length > 20 ? list.sublist(0, 20) : list;

  final updated = cap(
    sorted(
      library.where((m) => uploadEpoch(m) >= now - week),
      (a, b) => uploadEpoch(b).compareTo(uploadEpoch(a)),
    ),
  );
  final unread = cap(
    sorted(
      library.where((m) => m.user.unreadCount > 0),
      (a, b) => b.user.unreadCount.compareTo(a.user.unreadCount),
    ),
  );
  final paused = cap(
    sorted(
      library.where((m) {
        final last = lastReadEpoch(m);
        return last > 0 && last < now - thirtyDays && m.user.unreadCount > 0;
      }),
      (a, b) => lastReadEpoch(b).compareTo(lastReadEpoch(a)),
    ),
  );
  final topRated = cap(
    sorted(
      library.where(
        (m) => (m.metaData.rating ?? 0) > 0 && m.user.unreadCount > 0,
      ),
      (a, b) => (b.metaData.rating ?? 0).compareTo(a.metaData.rating ?? 0),
    ),
  );

  final l10n = context.l10n;
  return [
    if (updated.isNotEmpty)
      SmartShelfData(title: l10n.shelfUpdatedThisWeek, mangas: updated),
    if (unread.isNotEmpty) SmartShelfData(title: l10n.unread, mangas: unread),
    if (paused.isNotEmpty)
      SmartShelfData(title: l10n.shelfPaused, mangas: paused),
    if (topRated.isNotEmpty)
      SmartShelfData(title: l10n.shelfTopRated, mangas: topRated),
  ];
}

class _AutoShelf extends StatelessWidget {
  const _AutoShelf({required this.title, required this.mangas});

  final String title;
  final List<MangaDto> mangas;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              Icon(FluentIcons.sparkle_24_regular, size: 16, color: muted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${mangas.length}',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            itemCount: mangas.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) => _ShelfCard(manga: mangas[index]),
          ),
        ),
      ],
    );
  }
}
