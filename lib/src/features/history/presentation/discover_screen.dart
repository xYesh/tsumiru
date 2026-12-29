// Copyright (c) 2026 Contributors to the Suwayomi project
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../utils/extensions/custom_extensions.dart';
import '../data/reader_api_client.dart';

/// Discover page — MangaDex popular / trending / latest, proxied by reader-api
/// (MangaDex's API refuses cross-origin requests from our hostname).
class DiscoverScreen extends HookConsumerWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final section = useState('popular');

    final request = useMemoized(() {
      final base = ReaderApi.resolveBase();
      if (base == null) return Future<Map<String, dynamic>?>.value(null);
      return ReaderApi(base).getJson('/api/discover', {
        'section': section.value,
        'limit': '24',
      });
    }, [section.value]);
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
              child: coverUrl == null
                  ? Container(color: theme.colorScheme.surfaceContainerHighest)
                  : Image.network(
                      coverUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                      ),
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
