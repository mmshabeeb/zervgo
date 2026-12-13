import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/common.dart';
import '../../data/mock_backend.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

/// 9. Works tab
class WorksScreen extends ConsumerWidget {
  const WorksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final z = context.z;
    final cats = ref.watch(categoriesProvider);
    final counts = ref.watch(categoryCountsProvider).value;
    final featured = ref.watch(featuredProvider);
    final top = ref.watch(topRatedProvider);

    return Scaffold(
      appBar: zAppBar(context, 'Works', back: false),
      body: RefreshIndicator(
        color: ZColors.red,
        onRefresh: () async {
          ref.invalidate(featuredProvider);
          ref.invalidate(topRatedProvider);
          ref.invalidate(categoryCountsProvider);
          await ref.read(topRatedProvider.future);
        },
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(ZSpace.screenPad),
              child: Semantics(
                button: true,
                label: 'Search 30 services',
                child: InkWell(
                  borderRadius: BorderRadius.circular(ZRadius.input),
                  onTap: () => context.push('/search'),
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: z.surface,
                      borderRadius: BorderRadius.circular(ZRadius.input),
                      border: Border.all(color: z.line),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, color: z.textMuted),
                        const SizedBox(width: 10),
                        Text(
                          'Search 30 services',
                          style: TextStyle(color: z.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SectionHeader('All services'),
            cats.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(horizontal: ZSpace.screenPad),
                child: SkeletonCardList(count: 3, height: 80),
              ),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(categoriesProvider),
              ),
              data: (list) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: GridView.count(
                  crossAxisCount: 5,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: .72,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 4,
                  children: [
                    for (final c in list)
                      CategoryTile(
                        c,
                        compact: true,
                        muted: counts != null && (counts[c.id] ?? 0) == 0,
                        onTap: () => context.push('/category/${c.id}'),
                      ),
                  ],
                ),
              ),
            ),
            SectionHeader(
              'Featured workers',
              action: 'See all',
              onAction: () => context.push('/partners?kind=featured'),
            ),
            featured.when(
              loading: () => const SizedBox(
                height: 150,
                child: SkeletonCardList(count: 1, height: 150),
              ),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(featuredProvider),
              ),
              data: (list) => list.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: ZSpace.screenPad,
                      ),
                      child: Text(
                        'No featured workers in your area yet.',
                        style: TextStyle(color: z.textSecondary),
                      ),
                    )
                  : SizedBox(
                      height: 168,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: ZSpace.screenPad,
                        ),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _FeaturedCard(view: list[i]),
                      ),
                    ),
            ),
            SectionHeader(
              'Top rated workers',
              action: 'See all',
              onAction: () => context.push('/partners?kind=top'),
            ),
            top.when(
              loading: () => const PartnerSkeletons(),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(topRatedProvider),
              ),
              data: (list) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ZSpace.screenPad,
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < list.length && i < 5; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PartnerCard(
                          view: list[i],
                          rank: i + 1,
                          onTap: () =>
                              context.push('/partners/${list[i].partner.id}'),
                          onBook: () =>
                              context.push('/partners/${list[i].partner.id}'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.view});
  final PartnerView view;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final p = view.partner;
    return SizedBox(
      width: 150,
      child: ZCard(
        padding: EdgeInsets.zero,
        onTap: () => context.push('/partners/${p.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [ZColors.navy, ZColors.navy2],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(ZRadius.card - 1),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Avatar(p.name, size: 42),
                ),
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: ZColors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'FEATURED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: z.text,
                    ),
                  ),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${p.skillLabel} Â· ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: z.textSecondary,
                          ),
                        ),
                      ),
                      Icon(Icons.star_rounded, size: 13, color: z.warning),
                      Text(
                        ' ${p.rating.toStringAsFixed(1)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: z.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '${Money.rupees(p.hourlyPaise)}/hr',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: z.text,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        height: 30,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 30),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            backgroundColor: ZColors.red,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => context.push('/partners/${p.id}'),
                          child: const Text(
                            'Book',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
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

/// Category list / featured / top-rated list with filters.
class PartnerListScreen extends ConsumerStatefulWidget {
  const PartnerListScreen({super.key, this.categoryId, this.kind});
  final String? categoryId;
  final String? kind; // featured | top
  @override
  ConsumerState<PartnerListScreen> createState() => _PartnerListScreenState();
}

class _PartnerListScreenState extends ConsumerState<PartnerListScreen> {
  late PartnerQuery _q = PartnerQuery(
    categoryId: widget.categoryId,
    topRatedOnly: widget.kind == 'top',
    featuredOnly: widget.kind == 'featured',
  );

  String get _title {
    if (widget.kind == 'top') return 'Top rated workers';
    if (widget.kind == 'featured') return 'Featured workers';
    final c = ref
        .watch(categoriesProvider)
        .value
        ?.where((e) => e.id == widget.categoryId)
        .firstOrNull;
    return c?.name ?? 'Professionals';
  }

  bool get _filtersActive =>
      _q.availableNow ||
      _q.maxDistanceKm != null ||
      _q.minRating != null ||
      _q.maxHourlyPaise != null;

  Future<void> _openFilters() async {
    final r = await showModalBottomSheet<PartnerQuery>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(initial: _q),
    );
    if (r != null) setState(() => _q = r);
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final res = ref.watch(partnersProvider(_q));
    final plainList = widget.kind == null;
    return Scaffold(
      appBar: zAppBar(
        context,
        _title,
        actions: [
          if (plainList || widget.kind != null)
            IconButton(
              tooltip: 'Filters',
              onPressed: _openFilters,
              icon: Badge(
                isLabelVisible: _filtersActive,
                backgroundColor: ZColors.red,
                smallSize: 8,
                child: Icon(Icons.tune_rounded, color: z.text),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          if (plainList)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: ZSpace.screenPad,
                ),
                children: [
                  for (final s in PartnerSort.values) ...[
                    PillChip(
                      _sortLabel(s),
                      selected: _q.sort == s,
                      onTap: () => setState(() => _q = _q.copyWith(sort: s)),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          Expanded(
            child: res.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 12),
                child: PartnerSkeletons(count: 4),
              ),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(partnersProvider(_q)),
              ),
              data: (list) {
                var shown = list;
                if (widget.kind != null) {
                  if (_q.availableNow) {
                    shown = shown.where((v) => v.partner.isAvailableNow).toList();
                  }
                  if (_q.maxDistanceKm != null) {
                    shown = shown
                        .where((v) => v.distanceKm <= _q.maxDistanceKm!)
                        .toList();
                  }
                  if (_q.minRating != null) {
                    shown = shown
                        .where((v) => v.partner.rating >= _q.minRating!)
                        .toList();
                  }
                  if (_q.maxHourlyPaise != null) {
                    shown = shown
                        .where(
                          (v) => v.partner.hourlyPaise <= _q.maxHourlyPaise!,
                        )
                        .toList();
                  }
                }
                if (shown.isEmpty) {
                  return EmptyState(
                    icon: Icons.person_search_outlined,
                    title: _filtersActive
                        ? 'No matches'
                        : 'No professionals here yet',
                    message: _filtersActive
                        ? 'Try removing some filters.'
                        : 'No professionals are available for this service in your area. We can notify you when someone joins.',
                    actionLabel: _filtersActive ? 'Clear filters' : 'Notify me',
                    onAction: _filtersActive
                        ? () => setState(
                            () => _q = PartnerQuery(
                              categoryId: widget.categoryId,
                              topRatedOnly: widget.kind == 'top',
                              featuredOnly: widget.kind == 'featured',
                            ),
                          )
                        : () => showToast(context, 'Done! We will notify you.'),
                  );
                }
                return RefreshIndicator(
                  color: ZColors.red,
                  onRefresh: () async =>
                      ref.refresh(partnersProvider(_q).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(ZSpace.screenPad),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => PartnerCard(
                      view: shown[i],
                      rank: widget.kind == 'top' ? i + 1 : null,
                      showAvailability: true,
                      onTap: () =>
                          context.push('/partners/${shown[i].partner.id}'),
                      onBook: () =>
                          context.push('/partners/${shown[i].partner.id}'),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _sortLabel(PartnerSort s) => switch (s) {
    PartnerSort.recommended => 'Recommended',
    PartnerSort.nearest => 'Nearest',
    PartnerSort.rating => 'Rating',
    PartnerSort.priceLow => 'Price: low to high',
    PartnerSort.experience => 'Experience',
  };
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});
  final PartnerQuery initial;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late PartnerQuery q = widget.initial;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    Widget group(String t, List<Widget> chips) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t,
            style: TextStyle(fontWeight: FontWeight.w800, color: z.text),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      ),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filters',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: z.text,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () => q = PartnerQuery(
                        categoryId: q.categoryId,
                        topRatedOnly: q.topRatedOnly,
                        featuredOnly: q.featuredOnly,
                        sort: q.sort,
                      ),
                    ),
                    child: const Text('Reset'),
                  ),
                ],
              ),
              group('Availability', [
                PillChip(
                  'Available now',
                  selected: q.availableNow,
                  onTap: () => setState(
                    () => q = q.copyWith(availableNow: !q.availableNow),
                  ),
                ),
              ]),
              group('Distance', [
                for (final d in [2.0, 5.0, 10.0])
                  PillChip(
                    'Within ${d.toInt()} km',
                    selected: q.maxDistanceKm == d,
                    onTap: () => setState(
                      () => q = q.maxDistanceKm == d
                          ? q.copyWith(clearDistance: true)
                          : q.copyWith(maxDistanceKm: d),
                    ),
                  ),
              ]),
              group('Rating', [
                for (final r in [4.0, 4.5, 4.8])
                  PillChip(
                    '$r+',
                    icon: Icons.star_rounded,
                    selected: q.minRating == r,
                    onTap: () => setState(
                      () => q = q.minRating == r
                          ? q.copyWith(clearRating: true)
                          : q.copyWith(minRating: r),
                    ),
                  ),
              ]),
              group('Hourly price', [
                for (final p in [30000, 40000, 50000])
                  PillChip(
                    'Up to ${Money.rupees(p)}',
                    selected: q.maxHourlyPaise == p,
                    onTap: () => setState(
                      () => q = q.maxHourlyPaise == p
                          ? q.copyWith(clearPrice: true)
                          : q.copyWith(maxHourlyPaise: p),
                    ),
                  ),
              ]),
              PrimaryButton(
                label: 'Apply filters',
                onPressed: () => Navigator.pop(context, q),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Search with recent searches + suggestions; results grouped by category and worker.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _c = TextEditingController();
  Timer? _debounce;
  String _q = '';
  static const _recentKey = 'recent_searches';

  List<String> get _recent =>
      ref.read(sharedPrefsProvider).getStringList(_recentKey) ?? const [];

  void _remember(String q) {
    final s = q.trim();
    if (s.length < 2) return;
    final list = [
      s,
      ..._recent.where((e) => e.toLowerCase() != s.toLowerCase()),
    ].take(6).toList();
    ref.read(sharedPrefsProvider).setStringList(_recentKey, list);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _q = v.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Scaffold(
      appBar: AppBar(
        leading: const ZBackButton(),
        leadingWidth: 56,
        title: TextField(
          controller: _c,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: (v) {
            _remember(v);
            setState(() => _q = v.trim());
          },
          decoration: InputDecoration(
            hintText: 'Search electrician, cook, driver',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            suffixIcon: _c.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _c.clear();
                      setState(() => _q = '');
                    },
                  ),
          ),
        ),
        centerTitle: false,
      ),
      body: _q.isEmpty ? _suggestions(z) : _results(z),
    );
  }

  Widget _suggestions(ZPalette z) {
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final recent = _recent;
    return ListView(
      padding: const EdgeInsets.all(ZSpace.screenPad),
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent searches',
                  style: TextStyle(fontWeight: FontWeight.w800, color: z.text),
                ),
              ),
              TextButton(
                onPressed: () {
                  ref.read(sharedPrefsProvider).remove(_recentKey);
                  setState(() {});
                },
                child: const Text('Clear'),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in recent)
                PillChip(
                  r,
                  icon: Icons.history_rounded,
                  onTap: () {
                    _c.text = r;
                    setState(() => _q = r);
                  },
                ),
            ],
          ),
          const SizedBox(height: 22),
        ],
        Text(
          'Suggestions',
          style: TextStyle(fontWeight: FontWeight.w800, color: z.text),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in cats.take(10))
              PillChip(c.name, onTap: () => context.push('/category/${c.id}')),
          ],
        ),
      ],
    );
  }

  Widget _results(ZPalette z) {
    final res = ref.watch(searchProvider(_q));
    return res.when(
      loading: () => const Padding(
        padding: EdgeInsets.only(top: 12),
        child: PartnerSkeletons(count: 3),
      ),
      error: (e, _) => ErrorState(
        error: e,
        onRetry: () => ref.invalidate(searchProvider(_q)),
      ),
      data: (r) {
        if (r.categories.isEmpty && r.partners.isEmpty) {
          return EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No results for "$_q"',
            message: 'Check the spelling or try a different service.',
          );
        }
        return ListView(
          padding: const EdgeInsets.all(ZSpace.screenPad),
          children: [
            if (r.categories.isNotEmpty) ...[
              Text(
                'Services',
                style: TextStyle(fontWeight: FontWeight.w800, color: z.text),
              ),
              const SizedBox(height: 8),
              for (final c in r.categories)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.chevron_right_rounded,
                    color: z.textMuted,
                  ),
                  title: Text(
                    c.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    c.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    _remember(_q);
                    context.push('/category/${c.id}');
                  },
                ),
              const SizedBox(height: 14),
            ],
            if (r.partners.isNotEmpty) ...[
              Text(
                'Professionals',
                style: TextStyle(fontWeight: FontWeight.w800, color: z.text),
              ),
              const SizedBox(height: 8),
              for (final v in r.partners)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PartnerCard(
                    view: v,
                    onTap: () {
                      _remember(_q);
                      context.push('/partners/${v.partner.id}');
                    },
                    onBook: () => context.push('/partners/${v.partner.id}'),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

/// 17. Favorites
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});
  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  String? _cat;
  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final res = ref.watch(favoritePartnersProvider);
    return Scaffold(
      appBar: zAppBar(context, 'Favorites'),
      body: res.when(
        loading: () => const Padding(
          padding: EdgeInsets.only(top: 12),
          child: PartnerSkeletons(count: 4),
        ),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(favoritePartnersProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'No favorites yet',
              message: 'Tap the heart on a professional to save them here.',
              actionLabel: 'Browse services',
              onAction: () => context.go('/works'),
            );
          }
          final cats = {
            for (final v in list) v.partner.categoryId: v.partner.skillLabel,
          };
          final shown = _cat == null
              ? list
              : list.where((v) => v.partner.categoryId == _cat).toList();
          return Column(
            children: [
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: ZSpace.screenPad,
                  ),
                  children: [
                    PillChip(
                      'All',
                      selected: _cat == null,
                      onTap: () => setState(() => _cat = null),
                    ),
                    for (final e in cats.entries) ...[
                      const SizedBox(width: 8),
                      PillChip(
                        e.value,
                        selected: _cat == e.key,
                        onTap: () => setState(() => _cat = e.key),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(ZSpace.screenPad),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final v = shown[i];
                    return PartnerCard(
                      view: v,
                      showAvailability: true,
                      trailing: Semantics(
                        button: true,
                        label: 'Remove ${v.partner.name} from favorites',
                        child: InkWell(
                          onTap: () async {
                            await ref
                                .read(favoritesProvider.notifier)
                                .toggle(v.partner.id);
                            if (!context.mounted) return;
                            final m = ScaffoldMessenger.of(context);
                            m.hideCurrentSnackBar();
                            m.showSnackBar(
                              SnackBar(
                                content: Text('${v.partner.name} removed'),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  textColor: Colors.white,
                                  onPressed: () => ref
                                      .read(favoritesProvider.notifier)
                                      .toggle(v.partner.id),
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.favorite_rounded,
                              color: z.accent,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      onTap: () => context.push('/partners/${v.partner.id}'),
                      onBook: () => context.push('/partners/${v.partner.id}'),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
