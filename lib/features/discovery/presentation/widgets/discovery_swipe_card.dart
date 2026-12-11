import 'package:flutter/material.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/discovery/domain/entities/discovery_models.dart';

class DiscoverySwipeCard extends StatefulWidget {
  const DiscoverySwipeCard({
    super.key,
    required this.candidate,
    required this.onSwipeLeft,
    required this.onSwipeRight,
    required this.onTapDetail,
  });

  final FeedCandidate candidate;
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;
  final VoidCallback onTapDetail;

  @override
  State<DiscoverySwipeCard> createState() => _DiscoverySwipeCardState();
}

class _DiscoverySwipeCardState extends State<DiscoverySwipeCard> {
  int _photoIndex = 0;
  Offset _dragOffset = Offset.zero;
  bool _isDragging = false;

  @override
  void didUpdateWidget(covariant DiscoverySwipeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.candidate.userId != widget.candidate.userId) {
      _photoIndex = 0;
      _dragOffset = Offset.zero;
      _isDragging = false;
    }
  }

  List<String> get _photos {
    if (widget.candidate.photos.isNotEmpty) return widget.candidate.photos;
    if (widget.candidate.avatar.isNotEmpty) return [widget.candidate.avatar];
    return const [];
  }

  void _handleTapPhoto(TapUpDetails details, double width) {
    if (_photos.length <= 1) return;
    if (details.localPosition.dx < width * 0.35) {
      setState(() => _photoIndex = (_photoIndex - 1).clamp(0, _photos.length - 1));
    } else if (details.localPosition.dx > width * 0.65) {
      setState(() => _photoIndex = (_photoIndex + 1).clamp(0, _photos.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = widget.candidate;
    final photos = _photos;

    final swipeProgress = (_dragOffset.dx / 120).clamp(-1.0, 1.0);
    final angle = swipeProgress * 0.14;

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onPanStart: (_) => setState(() => _isDragging = true),
          onPanUpdate: (details) {
            setState(() {
              _dragOffset += details.delta;
            });
          },
          onPanEnd: (_) {
            final dx = _dragOffset.dx;
            setState(() {
              _isDragging = false;
              _dragOffset = Offset.zero;
            });
            if (dx > 95) {
              widget.onSwipeRight();
            } else if (dx < -95) {
              widget.onSwipeLeft();
            }
          },
          child: AnimatedContainer(
            duration: _isDragging
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            transform: Matrix4.identity()
              ..translateByDouble(_dragOffset.dx, _dragOffset.dy * 0.25, 0, 1)
              ..rotateZ(angle),
            transformAlignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: colors.border),
              boxShadow: isDark
                  ? const []
                  : [
                      BoxShadow(
                        color: colors.ink.withValues(alpha: 0.10),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(27),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Background photo or gradient fallback
                  GestureDetector(
                    onTapUp: (d) => _handleTapPhoto(d, constraints.maxWidth),
                    child: photos.isNotEmpty
                        ? Image.network(
                            photos[_photoIndex.clamp(0, photos.length - 1)],
                            fit: BoxFit.cover,
                            cacheWidth: 900,
                            errorBuilder: (_, _, _) =>
                                _buildPhotoFallback(colors, c.name),
                          )
                        : _buildPhotoFallback(colors, c.name),
                  ),

                  // Top photo indicator bars
                  if (photos.length > 1)
                    Positioned(
                      top: 12,
                      left: 14,
                      right: 14,
                      child: Row(
                        children: List.generate(photos.length, (idx) {
                          final active = idx == _photoIndex;
                          return Expanded(
                            child: Container(
                              height: 3.5,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: active
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.38),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                  // Top-left AI Compatibility Pill
                  Positioned(
                    top: photos.length > 1 ? 26 : 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient: colors.loveGradient,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${c.compatibilityScore}% Hợp gu',
                            style: textTheme.labelMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Swipe LIKE / PASS stamp overlays
                  if (swipeProgress > 0.2)
                    Positioned(
                      top: 72,
                      left: 24,
                      child: Opacity(
                        opacity: swipeProgress.clamp(0.0, 1.0),
                        child: _swipeStamp('THÍCH', const Color(0xFF2EAD74)),
                      ),
                    ),
                  if (swipeProgress < -0.2)
                    Positioned(
                      top: 72,
                      right: 24,
                      child: Opacity(
                        opacity: (-swipeProgress).clamp(0.0, 1.0),
                        child: _swipeStamp('BỎ QUA', const Color(0xFFEF4444)),
                      ),
                    ),

                  // Bottom dark gradient scrim + profile info
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: widget.onTapDetail,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(18, 56, 18, 18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.72),
                              Colors.black.withValues(alpha: 0.90),
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${c.name}, ${c.age}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.headlineSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.keyboard_arrow_up_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            if (c.distanceKm != null || c.province.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 14,
                                    color: Colors.white70,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    [
                                      if (c.distanceKm != null)
                                        'Cách bạn ${c.distanceKm} km',
                                      if (c.province.isNotEmpty) c.province,
                                    ].join(' · '),
                                    style: textTheme.bodySmall?.copyWith(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (c.compatibilityReason.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.18),
                                  ),
                                ),
                                child: Text(
                                  '✨ ${c.compatibilityReason}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: Colors.white,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                            if (c.interests.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: c.interests.take(4).map((tag) {
                                  final isShared =
                                      c.sharedInterests.contains(tag);
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isShared
                                          ? colors.primaryRose.withValues(
                                              alpha: 0.85,
                                            )
                                          : Colors.white.withValues(
                                              alpha: 0.16,
                                            ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      tag,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhotoFallback(LoveSyncColors colors, String name) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.surfaceWarm, colors.primaryRoseSoft],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 72,
          fontWeight: FontWeight.w800,
          color: colors.primaryRoseDeep,
        ),
      ),
    );
  }

  Widget _swipeStamp(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 3),
        color: Colors.black26,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}
