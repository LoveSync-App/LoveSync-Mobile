import 'package:flutter/material.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/discovery/domain/entities/discovery_models.dart';

class DiscoveryProfileDetailSheet extends StatelessWidget {
  const DiscoveryProfileDetailSheet({
    super.key,
    required this.candidate,
    required this.onPass,
    required this.onLike,
  });

  final FeedCandidate candidate;
  final VoidCallback onPass;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final c = candidate;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.name}, ${c.age}',
                                style: textTheme.headlineSmall?.copyWith(
                                  color: colors.ink,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (c.distanceKm != null ||
                                  c.province.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  [
                                    if (c.distanceKm != null)
                                      'Cách bạn ${c.distanceKm} km',
                                    if (c.province.isNotEmpty) c.province,
                                  ].join(' · '),
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colors.inkMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            gradient: colors.loveGradient,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '✨ ${c.compatibilityScore}%',
                            style: textTheme.labelLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (c.compatibilityReason.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [colors.surfaceWarm, colors.surface],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lý do AI gợi ý hai bạn',
                              style: textTheme.labelLarge?.copyWith(
                                color: colors.primaryRoseDeep,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              c.compatibilityReason,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.ink,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (c.aiPersona != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vibe: ${c.aiPersona!.vibeTitle}',
                              style: textTheme.titleSmall?.copyWith(
                                color: colors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              c.aiPersona!.vibeSummary,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.inkMuted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _metaPill(
                                  Icons.favorite_outline_rounded,
                                  c.aiPersona!.loveLanguage,
                                  colors,
                                ),
                                _metaPill(
                                  Icons.chat_bubble_outline_rounded,
                                  c.aiPersona!.communicationStyle,
                                  colors,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (c.bio.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Giới thiệu',
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.bio,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.inkMuted,
                          height: 1.5,
                        ),
                      ),
                    ],
                    if (c.interests.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Sở thích',
                        style: textTheme.titleSmall?.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: c.interests.map((tag) {
                          final isShared = c.sharedInterests.contains(tag);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isShared
                                  ? colors.primaryRoseSoft
                                  : colors.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isShared
                                    ? colors.primaryRose
                                    : colors.border,
                              ),
                            ),
                            child: Text(
                              isShared ? '💕 $tag' : tag,
                              style: textTheme.labelMedium?.copyWith(
                                color: isShared
                                    ? colors.primaryRoseDeep
                                    : colors.ink,
                                fontWeight: isShared
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          side: BorderSide(color: colors.border),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          onPass();
                        },
                        icon: Icon(Icons.close_rounded, color: colors.inkMuted),
                        label: Text(
                          'Bỏ qua',
                          style: TextStyle(
                            color: colors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: colors.loveGradient,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                            onLike();
                          },
                          icon: const Icon(
                            Icons.favorite_rounded,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Thích',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _metaPill(IconData icon, String label, LoveSyncColors colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceWarm,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.primaryRose),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: colors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class DiscoveryFilterResult {
  const DiscoveryFilterResult({
    required this.interestedIn,
    required this.minAge,
    required this.maxAge,
    required this.maxDistanceKm,
  });

  final List<String> interestedIn;
  final int minAge;
  final int maxAge;
  final int maxDistanceKm;
}

class DiscoveryFilterSheet extends StatefulWidget {
  const DiscoveryFilterSheet({
    super.key,
    required this.initialInterestedIn,
    required this.initialPreferences,
  });

  final List<String> initialInterestedIn;
  final DiscoveryPreferences initialPreferences;

  @override
  State<DiscoveryFilterSheet> createState() => _DiscoveryFilterSheetState();
}

class _DiscoveryFilterSheetState extends State<DiscoveryFilterSheet> {
  late Set<String> _interestedIn;
  late RangeValues _ageRange;
  late double _maxDistanceKm;

  @override
  void initState() {
    super.initState();
    _interestedIn = widget.initialInterestedIn.isEmpty
        ? {'FEMALE', 'MALE'}
        : Set<String>.from(widget.initialInterestedIn);
    _ageRange = RangeValues(
      widget.initialPreferences.minAge.toDouble().clamp(18, 60),
      widget.initialPreferences.maxAge.toDouble().clamp(18, 60),
    );
    _maxDistanceKm = widget.initialPreferences.maxDistanceKm
        .toDouble()
        .clamp(5, 500);
  }

  void _toggleGender(String g) {
    setState(() {
      if (_interestedIn.contains(g)) {
        if (_interestedIn.length > 1) _interestedIn.remove(g);
      } else {
        _interestedIn.add(g);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Bộ lọc Khám phá',
            style: textTheme.titleLarge?.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Hiển thị cho tôi',
            style: textTheme.titleSmall?.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _genderBtn('Nam', 'MALE', colors),
              const SizedBox(width: 10),
              _genderBtn('Nữ', 'FEMALE', colors),
              const SizedBox(width: 10),
              _genderBtn('Khác', 'OTHER', colors),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Độ tuổi',
                style: textTheme.titleSmall?.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${_ageRange.start.round()} – ${_ageRange.end.round()} tuổi',
                style: textTheme.labelLarge?.copyWith(
                  color: colors.primaryRose,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          RangeSlider(
            values: _ageRange,
            min: 18,
            max: 60,
            divisions: 42,
            activeColor: colors.primaryRose,
            inactiveColor: colors.primaryRoseSoft,
            onChanged: (v) => setState(() => _ageRange = v),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Khoảng cách tối đa',
                style: textTheme.titleSmall?.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                _maxDistanceKm >= 500
                    ? 'Toàn quốc'
                    : '${_maxDistanceKm.round()} km',
                style: textTheme.labelLarge?.copyWith(
                  color: colors.primaryRose,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: _maxDistanceKm,
            min: 5,
            max: 500,
            divisions: 99,
            activeColor: colors.primaryRose,
            inactiveColor: colors.primaryRoseSoft,
            onChanged: (v) => setState(() => _maxDistanceKm = v),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: colors.loveGradient,
                borderRadius: BorderRadius.circular(999),
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: const StadiumBorder(),
                ),
                onPressed: () {
                  Navigator.of(context).pop(
                    DiscoveryFilterResult(
                      interestedIn: _interestedIn.toList(),
                      minAge: _ageRange.start.round(),
                      maxAge: _ageRange.end.round(),
                      maxDistanceKm: _maxDistanceKm.round(),
                    ),
                  );
                },
                child: const Text(
                  'Áp dụng bộ lọc',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _genderBtn(String label, String key, LoveSyncColors colors) {
    final selected = _interestedIn.contains(key);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _toggleGender(key),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.primaryRoseSoft : colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.primaryRose : colors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? colors.primaryRoseDeep : colors.ink,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class MatchCelebrationDialog extends StatelessWidget {
  const MatchCelebrationDialog({
    super.key,
    required this.match,
    required this.myAvatar,
  });

  final MatchPreview match;
  final String myAvatar;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: colors.primaryRoseSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '✨ ${match.compatibilityScore}% Hợp gu',
                style: textTheme.labelLarge?.copyWith(
                  color: colors.primaryRoseDeep,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Hai bạn đã hợp gu!',
              style: textTheme.headlineSmall?.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bạn và ${match.partnerName} đều đã thích nhau.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _avatarCircle(myAvatar, 'Bạn', colors),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: colors.loveGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                _avatarCircle(match.partnerAvatar, match.partnerName, colors),
              ],
            ),
            if (match.compatibilityReason.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceWarm,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  match.compatibilityReason,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.ink,
                    height: 1.4,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: colors.loveGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => Navigator.of(context).pop(true),
                  icon: const Icon(
                    Icons.chat_bubble_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: const Text(
                    'Nhắn tin ngay',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Tiếp tục khám phá',
                style: TextStyle(
                  color: colors.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatarCircle(String url, String fallbackName, LoveSyncColors colors) {
    final initial = fallbackName.isNotEmpty
        ? fallbackName[0].toUpperCase()
        : '?';
    return CircleAvatar(
      radius: 38,
      backgroundColor: colors.primaryRoseSoft,
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      child: url.isEmpty
          ? Text(
              initial,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: colors.primaryRoseDeep,
              ),
            )
          : null,
    );
  }
}
