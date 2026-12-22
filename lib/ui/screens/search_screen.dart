import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_info.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_motion.dart';
import '../../core/design/app_spacing.dart';
import '../../core/design/app_typography.dart';
import '../../core/utils/place_labels.dart';
import '../../core/utils/system_ui.dart';
import '../../domain/models/place.dart';
import '../../l10n/app_strings.dart';
import '../../state/place_search_controller.dart';
import '../../state/providers.dart';
import '../../theme_engine/atmosphere_context.dart';
import '../shared/app_snack.dart';
import '../shared/circular_glass_button.dart';
import '../shared/paper_background.dart';
import '../shared/pressable.dart';
import '../shared/section_header.dart';
import '../shared/shimmer.dart';
import '../shared/status_views.dart';
import '../shared/tone_card.dart';

/// City search with debounce, recent searches, popular cities and clear
/// loading / empty / error states.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    ref.read(placeSearchProvider.notifier).onQueryChanged(value);
    setState(() {});
  }

  void _clear() {
    _controller.clear();
    ref.read(placeSearchProvider.notifier).clear();
    setState(() {});
    _focusNode.requestFocus();
  }

  Future<void> _select(Place place) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final strings = ref.read(stringsProvider);
    final displayName = localizedPlaceName(place, strings);
    final subtitle = localizedPlaceSubtitle(place, strings);
    await ref.read(weatherProvider.notifier).selectPlace(place);
    if (!mounted) return;
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          icon: Icons.check_rounded,
          title: strings('toast.locationUpdated'),
          subtitle: subtitle.isEmpty
              ? displayName
              : '$displayName, ${subtitle.split(',').last.trim()}',
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(placeSearchProvider);
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final weather = ref.watch(weatherProvider);
    final report = weather.report;
    final atmosphere = report != null
        ? atmosphereForReport(report, settings.displayMode)
        : placeholderAtmosphere(mode: settings.displayMode);
    final page = AppSpacing.page(MediaQuery.sizeOf(context).width);
    final hasQuery = _controller.text.trim().isNotEmpty;

    Widget content;
    switch (search.status) {
      case SearchStatus.idle:
        content = _IdleContent(
          recent: settings.recentSearches,
          strings: strings,
          onSelect: _select,
          onClearRecent: () =>
              ref.read(settingsProvider.notifier).clearRecentSearches(),
        );
      case SearchStatus.loading:
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LinearProgressIndicator(
              minHeight: 2,
              color: AppColors.accent,
              backgroundColor: AppColors.mist,
            ),
            Expanded(
              child: search.results.isEmpty
                  ? const _SearchSkeleton()
                  : _ResultsList(
                      results: search.results,
                      strings: strings,
                      onSelect: null,
                    ),
            ),
          ],
        );
      case SearchStatus.success:
        content = _ResultsList(
          results: search.results,
          strings: strings,
          onSelect: _select,
        );
      case SearchStatus.empty:
        content = StateMessage(
          icon: Icons.search_off_rounded,
          title: strings('search.noResults'),
          message: strings('search.noResultsBody'),
        );
      case SearchStatus.error:
        content = StateMessage(
          icon: Icons.cloud_off_rounded,
          title: strings('search.error'),
          message: strings('search.errorBody'),
          actionLabel: strings('common.retry'),
          onAction: () => ref.read(placeSearchProvider.notifier).retry(),
        );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: paperOverlay,
      child: Scaffold(
        backgroundColor: AppColors.paper,
        body: PaperBackground(
          atmosphere: atmosphere,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(page - 6, 8, page, 4),
                  child: Row(
                    children: [
                      CircularGlassButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: strings('common.back'),
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          strings('search.title'),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.screenTitle.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    page,
                    AppSpacing.sm,
                    page,
                    AppSpacing.xs,
                  ),
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: AppColors.line),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.ink.withValues(alpha: 0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                          spreadRadius: -6,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: AppColors.slate,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            autofocus: true,
                            textInputAction: TextInputAction.search,
                            onChanged: _onChanged,
                            onSubmitted: (value) => ref
                                .read(placeSearchProvider.notifier)
                                .submit(value),
                            style: AppTypography.body.copyWith(
                              color: AppColors.ink,
                            ),
                            cursorColor: AppColors.accent,
                            decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText: strings('search.hint'),
                              hintStyle: AppTypography.body.copyWith(
                                color: AppColors.slate,
                              ),
                            ),
                          ),
                        ),
                        if (hasQuery)
                          Semantics(
                            button: true,
                            label: strings('search.clear'),
                            child: Pressable(
                              onTap: _clear,
                              semanticLabel: strings('search.clear'),
                              excludeChildSemantics: true,
                              pressedScale: 0.9,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 19,
                                  color: AppColors.slate,
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 16),
                      ],
                    ),
                  ),
                ),
                Expanded(child: content),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IdleContent extends StatelessWidget {
  const _IdleContent({
    required this.recent,
    required this.strings,
    required this.onSelect,
    required this.onClearRecent,
  });

  final List<Place> recent;
  final AppStrings strings;
  final ValueChanged<Place> onSelect;
  final VoidCallback onClearRecent;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final page = AppSpacing.page(media.size.width);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        page,
        AppSpacing.sm,
        page,
        media.padding.bottom + AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (recent.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SectionHeader(
                    title: strings('search.recent'),
                    fontSize: 16,
                    trailing: Pressable(
                      onTap: onClearRecent,
                      semanticLabel: strings('search.clearRecent'),
                      excludeChildSemantics: true,
                      pressedScale: 0.95,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        child: Text(
                          strings('search.clearRecent'),
                          style: AppTypography.caption.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final place in recent)
                      _RecentChip(
                        place: place,
                        name: localizedPlaceName(place, strings),
                        onTap: () => onSelect(place),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: SectionHeader(
                  title: strings('search.popular'),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth = (constraints.maxWidth - AppSpacing.sm) / 2;
                  return Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final item in popularPlaces)
                        SizedBox(
                          width: cardWidth,
                          child: _PopularCard(
                            item: item,
                            name: localizedPlaceName(item.place, strings),
                            country: item.place.country ?? '',
                            onTap: () => onSelect(item.place),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentChip extends StatelessWidget {
  const _RecentChip({
    required this.place,
    required this.name,
    required this.onTap,
  });

  final Place place;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: name,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.95,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
                spreadRadius: -4,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.history_rounded,
                size: 16,
                color: AppColors.slate,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.detail.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopularCard extends StatelessWidget {
  const _PopularCard({
    required this.item,
    required this.name,
    required this.country,
    required this.onTap,
  });

  final PopularPlace item;
  final String name;
  final String country;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final flag = item.place.flagEmoji;
    return Semantics(
      button: true,
      label: '$name, $country',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.97,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
                spreadRadius: -8,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 78,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(item.tintA), Color(item.tintB)],
                          ),
                        ),
                      ),
                      CustomPaint(
                        painter: _SkylinePainter(
                          seed: item.place.name.hashCode,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.86),
                            shape: BoxShape.circle,
                          ),
                          child: flag.isEmpty
                              ? const Icon(
                                  Icons.place_rounded,
                                  size: 14,
                                  color: AppColors.accent,
                                )
                              : Text(
                                  flag,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.2,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyStrong.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      country,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft pastel city skyline painted inside popular-city cards.
class _SkylinePainter extends CustomPainter {
  const _SkylinePainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rnd = _Lcg(seed);
    // Soft sun.
    canvas.drawCircle(
      Offset(w * 0.78, h * 0.3),
      h * 0.17,
      Paint()..color = AppColors.white.withValues(alpha: 0.55),
    );
    // Two depth layers of buildings.
    for (var layer = 0; layer < 2; layer++) {
      final paint = Paint()
        ..color = AppColors.white.withValues(alpha: layer == 0 ? 0.42 : 0.72);
      final baseY = h * (layer == 0 ? 0.86 : 0.98);
      var x = -w * 0.02 + layer * w * 0.05;
      while (x < w) {
        final bw = w * (0.07 + rnd.next() * 0.09);
        final bh =
            h *
            (layer == 0 ? 0.28 + rnd.next() * 0.26 : 0.16 + rnd.next() * 0.22);
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(x, baseY - bh, bw, bh),
          topLeft: const Radius.circular(2),
          topRight: const Radius.circular(2),
        );
        canvas.drawRRect(rect, paint);
        if (layer == 1) {
          // Window dots on the front layer.
          final win = Paint()
            ..color = Color.lerp(
              AppColors.white,
              AppColors.accentSoft,
              0.4,
            )!.withValues(alpha: 0.75);
          final cols = (bw / (w * 0.035)).floor().clamp(1, 3);
          final rows = (bh / (h * 0.12)).floor().clamp(1, 3);
          for (var c = 0; c < cols; c++) {
            for (var r = 0; r < rows; r++) {
              canvas.drawCircle(
                Offset(
                  x + bw * (c + 1) / (cols + 1),
                  baseY - bh + bh * (r + 1) / (rows + 1),
                ),
                w * 0.007,
                win,
              );
            }
          }
        }
        x += bw + w * 0.012;
      }
    }
    // Ground line.
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.96, w, h * 0.06),
      Paint()..color = AppColors.white.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_SkylinePainter oldDelegate) => oldDelegate.seed != seed;
}

class _Lcg {
  _Lcg(int seed) : _state = (seed & 0x7FFFFFFF) | 1;

  int _state;

  double next() {
    _state = (_state * 1103515245 + 12345) & 0x7FFFFFFF;
    return (_state % 1000) / 1000;
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({
    required this.results,
    required this.strings,
    required this.onSelect,
  });

  final List<Place> results;
  final AppStrings strings;
  final ValueChanged<Place>? onSelect;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final page = AppSpacing.page(media.size.width);
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        page,
        AppSpacing.sm,
        page,
        media.padding.bottom + AppSpacing.xl,
      ),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final place = results[index];
        final name = localizedPlaceName(place, strings);
        final subtitle = localizedPlaceSubtitle(place, strings);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: ToneCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                radius: 20,
                onTap: onSelect == null ? null : () => onSelect!(place),
                semanticLabel: subtitle.isEmpty ? name : '$name, $subtitle',
                child: _PlaceRowBody(
                  place: place,
                  name: name,
                  subtitle: subtitle,
                  enabled: onSelect != null,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PlaceRowBody extends StatelessWidget {
  const _PlaceRowBody({
    required this.place,
    required this.name,
    required this.subtitle,
    required this.enabled,
  });

  final Place place;
  final String name;
  final String subtitle;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final flag = place.flagEmoji;
    return AnimatedOpacity(
      duration: AppMotion.micro,
      opacity: enabled ? 1 : 0.55,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.mist,
                shape: BoxShape.circle,
              ),
              child: flag.isEmpty
                  ? const Icon(
                      Icons.place_rounded,
                      size: 18,
                      color: AppColors.accent,
                    )
                  : Text(
                      flag,
                      style: const TextStyle(fontSize: 18, height: 1.2),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyStrong.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.slate,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.slate,
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchSkeleton extends StatelessWidget {
  const _SearchSkeleton();

  @override
  Widget build(BuildContext context) {
    final page = AppSpacing.page(MediaQuery.sizeOf(context).width);
    return Semantics(
      label: 'Searching',
      liveRegion: true,
      child: ExcludeSemantics(
        child: Shimmer(
          child: ListView.builder(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              page,
              AppSpacing.sm,
              page,
              AppSpacing.xl,
            ),
            itemCount: 5,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: ToneCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                radius: 20,
                child: Row(
                  children: const [
                    SkeletonCircle(size: 38),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 120, height: 14),
                          SizedBox(height: 8),
                          SkeletonBox(width: 80, height: 11),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
