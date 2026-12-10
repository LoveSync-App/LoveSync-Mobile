import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/calendar/data/repositories/calendar_repository_impl.dart';
import 'package:lovesync_mobile/features/calendar/domain/entities/calendar_event.dart';
import 'package:lovesync_mobile/features/calendar/domain/usecases/get_calendar_event.dart';
import 'package:lovesync_mobile/features/calendar/domain/usecases/get_calendar_events.dart';
import 'package:provider/provider.dart';

const Color _kAppointmentAccent = Color(0xFF5B8DEF);

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late final GetCalendarEvents _getCalendarEvents;
  late final GetCalendarEvent _getCalendarEvent;
  final List<CalendarEvent> _events = [];

  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _hasLoadedOnce = false;
  bool _wasVisible = false;
  String? _openingEventId;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _visibleMonth = DateTime(today.year, today.month);
    _selectedDate = DateTime(today.year, today.month, today.day);
    final repository = CalendarRepositoryImpl.fromDio(
      context.read<DioClient>().dio,
    );
    _getCalendarEvents = GetCalendarEvents(repository);
    _getCalendarEvent = GetCalendarEvent(repository);
    _loadMonth();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isVisible = TickerMode.of(context);
    if (isVisible && !_wasVisible && _hasLoadedOnce) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadMonth(showLoading: false);
      });
    }
    _wasVisible = isVisible;
  }

  Future<void> _loadMonth({bool showLoading = true}) async {
    if (_isFetching) return;
    _isFetching = true;
    if (showLoading && mounted) setState(() => _isLoading = true);

    final from = DateTime(_visibleMonth.year, _visibleMonth.month);
    final to = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
    ).subtract(const Duration(milliseconds: 1));

    try {
      final events = await _getCalendarEvents(from: from, to: to);
      events.sort((first, second) {
        return first.occurrenceAt.compareTo(second.occurrenceAt);
      });
      if (!mounted) return;
      setState(() {
        _events
          ..clear()
          ..addAll(events);
      });
    } on DioException catch (error) {
      if (mounted) _showError(_errorMessage(error, 'Không tải được lịch.'));
    } finally {
      _isFetching = false;
      _hasLoadedOnce = true;
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _changeMonth(int offset) {
    HapticFeedback.selectionClick();
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + offset);
    setState(() {
      _visibleMonth = next;
      _selectedDate = DateTime(next.year, next.month, 1);
    });
    _loadMonth();
  }

  void _goToToday() {
    HapticFeedback.selectionClick();
    final today = DateTime.now();
    final changedMonth =
        today.year != _visibleMonth.year || today.month != _visibleMonth.month;
    setState(() {
      _visibleMonth = DateTime(today.year, today.month);
      _selectedDate = DateTime(today.year, today.month, today.day);
    });
    if (changedMonth) _loadMonth();
  }

  Future<void> _openCreateEvent() async {
    final now = DateTime.now();
    final initialDate = _sameDate(_selectedDate, now)
        ? now.add(const Duration(hours: 1))
        : DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
            18,
          );
    final created = await context.push<bool>(
      AppRoutePaths.calendarEventCreate,
      extra: CalendarEventRouteExtra(initialDate: initialDate),
    );
    if (created == true && mounted) {
      await _loadMonth(showLoading: false);
    }
  }

  Future<void> _openEvent(CalendarEvent summary) async {
    if (_openingEventId != null) return;
    setState(() => _openingEventId = summary.id);

    CalendarEvent event = summary;
    try {
      final detail = await _getCalendarEvent(summary.id);
      event = CalendarEvent(
        id: detail.id,
        type: detail.type,
        title: detail.title,
        description: detail.description,
        startsAt: detail.startsAt,
        occurrenceAt: summary.occurrenceAt,
        occurrenceKey: summary.occurrenceKey,
        location: detail.location,
        recurrence: detail.recurrence,
        reminderEnabled: detail.reminderEnabled,
        reminderMinutesBefore: detail.reminderMinutesBefore,
        nextReminderAt: detail.nextReminderAt,
      );
    } on DioException {
      // The list response still contains enough data to edit the event.
    } finally {
      if (mounted) setState(() => _openingEventId = null);
    }
    if (!mounted) return;

    final changed = await context.push<bool>(
      AppRoutePaths.calendarEventDetailPath(event.id),
      extra: CalendarEventRouteExtra(event: event),
    );
    if (changed == true && mounted) {
      await _loadMonth(showLoading: false);
    }
  }

  List<CalendarEvent> _eventsOn(DateTime date) {
    return _events.where((event) {
      final occurrence = event.occurrenceAt;
      return occurrence.year == date.year &&
          occurrence.month == date.month &&
          occurrence.day == date.day;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedEvents = _eventsOn(_selectedDate);

    return Scaffold(
      body: Stack(
        children: [
          RefreshIndicator(
            color: colors.primaryRose,
            onRefresh: () => _loadMonth(showLoading: false),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
              children: [
                _CalendarHeader(
                  visibleMonth: _visibleMonth,
                  onPrevious: () => _changeMonth(-1),
                  onNext: () => _changeMonth(1),
                  onToday: _goToToday,
                ),
                const SizedBox(height: 14),
                _MonthCalendar(
                  visibleMonth: _visibleMonth,
                  selectedDate: _selectedDate,
                  events: _events,
                  isLoading: _isLoading,
                  onSelected: (date) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDate = date);
                  },
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: colors.loveGradient,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedDateLabel(_selectedDate),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colors.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceWarm,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: colors.border.withValues(alpha: 0.75),
                        ),
                      ),
                      child: Text(
                        '${selectedEvents.length} sự kiện',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: colors.primaryRose,
                        ),
                      ),
                    ),
                  )
                else if (selectedEvents.isEmpty)
                  _EmptyDateCard(onAddEvent: _openCreateEvent)
                else
                  ...selectedEvents.map(
                    (event) => Padding(
                      key: ValueKey(event.occurrenceKey),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _EventCard(
                        event: event,
                        isOpening: _openingEventId == event.id,
                        onTap: () => _openEvent(event),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            right: 20,
            bottom: 16,
            child: _buildAddFab(colors, isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildAddFab(LoveSyncColors colors, bool isDark) {
    return Tooltip(
      message: 'Thêm sự kiện mới',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: colors.loveGradient,
          shape: BoxShape.circle,
          border: isDark
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1,
                )
              : null,
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: colors.primaryRose.withValues(alpha: 0.34),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _openCreateEvent,
            child: const SizedBox(
              width: 56,
              height: 56,
              child: Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _selectedDateLabel(DateTime date) {
    final today = DateTime.now();
    if (_sameDate(date, today)) return 'Hôm nay';
    final raw = DateFormat("EEEE, dd 'tháng' MM", 'vi_VN').format(date);
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  bool _sameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  String _errorMessage(DioException error, String fallback) {
    final data = error.response?.data;
    if (data is Map) {
      final message = data['message'] ?? data['error'];
      if (message != null) return message.toString();
    }
    return fallback;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader({
    required this.visibleMonth,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime visibleMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            children: [
              Text(
                'Tháng ${visibleMonth.month}',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.ink,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceWarm,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  visibleMonth.year.toString(),
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        Material(
          color: colors.primaryRoseSoft,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onToday,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                'Hôm nay',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.primaryRose,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _NavCircleButton(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Tháng trước',
          onTap: onPrevious,
        ),
        const SizedBox(width: 6),
        _NavCircleButton(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Tháng sau',
          onTap: onNext,
        ),
      ],
    );
  }
}

class _NavCircleButton extends StatelessWidget {
  const _NavCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surface,
        shape: CircleBorder(side: BorderSide(color: colors.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 20, color: colors.ink),
          ),
        ),
      ),
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.visibleMonth,
    required this.selectedDate,
    required this.events,
    required this.isLoading,
    required this.onSelected,
  });

  static const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final List<CalendarEvent> events;
  final bool isLoading;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final firstDay = DateTime(visibleMonth.year, visibleMonth.month);
    final daysInMonth = DateTime(
      visibleMonth.year,
      visibleMonth.month + 1,
      0,
    ).day;
    final leadingEmptyCells = firstDay.weekday - 1;
    final cellCount = ((leadingEmptyCells + daysInMonth + 6) ~/ 7) * 7;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.border),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: colors.primaryRose.withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < weekdays.length; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      weekdays[i],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: i >= 5
                            ? colors.primaryRose.withValues(alpha: 0.85)
                            : colors.inkMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (isLoading)
            SizedBox(
              height: 256,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: colors.primaryRose,
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cellCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 0.9,
              ),
              itemBuilder: (context, index) {
                final day = index - leadingEmptyCells + 1;
                if (day < 1 || day > daysInMonth) {
                  return const SizedBox.shrink();
                }
                final date = DateTime(
                  visibleMonth.year,
                  visibleMonth.month,
                  day,
                );
                return _CalendarDay(
                  date: date,
                  selected: _sameDate(date, selectedDate),
                  today: _sameDate(date, DateTime.now()),
                  events: _eventsOn(date),
                  onTap: () => onSelected(date),
                );
              },
            ),
          const SizedBox(height: 10),
          Divider(height: 1, color: colors.border.withValues(alpha: 0.7)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendChip(
                dotColor: _kAppointmentAccent,
                label: 'Lịch hẹn',
                textColor: colors.inkMuted,
              ),
              const SizedBox(width: 18),
              _LegendChip(
                dotColor: colors.primaryRose,
                label: 'Ngày quan trọng',
                textColor: colors.inkMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<CalendarEvent> _eventsOn(DateTime date) {
    return events
        .where((event) => _sameDate(event.occurrenceAt, date))
        .toList();
  }

  bool _sameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.dotColor,
    required this.label,
    required this.textColor,
  });

  final Color dotColor;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.date,
    required this.selected,
    required this.today,
    required this.events,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool today;
  final List<CalendarEvent> events;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final hasAppointment = events.any(
      (event) => event.type == CalendarEventType.appointment,
    );
    final hasImportantDate = events.any(
      (event) => event.type == CalendarEventType.importantDate,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            gradient: selected ? colors.loveGradient : null,
            color: !selected && today ? colors.primaryRoseSoft : null,
            borderRadius: BorderRadius.circular(14),
            border: today && !selected
                ? Border.all(color: colors.primaryRose, width: 1.3)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                date.day.toString(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected || today
                      ? FontWeight.w800
                      : FontWeight.w500,
                  color: selected
                      ? Colors.white
                      : today
                      ? colors.primaryRose
                      : colors.ink,
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasAppointment)
                      _EventDot(
                        color: selected ? Colors.white : _kAppointmentAccent,
                      ),
                    if (hasAppointment && hasImportantDate)
                      const SizedBox(width: 3),
                    if (hasImportantDate)
                      _EventDot(
                        color: selected
                            ? const Color(0xFFFFD6E5)
                            : colors.primaryRose,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventDot extends StatelessWidget {
  const _EventDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5.5,
      height: 5.5,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.isOpening,
    required this.onTap,
  });

  final CalendarEvent event;
  final bool isOpening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAppointment = event.type == CalendarEventType.appointment;
    final accent = isAppointment ? _kAppointmentAccent : colors.primaryRose;
    final softBg = isAppointment
        ? _kAppointmentAccent.withValues(alpha: isDark ? 0.2 : 0.12)
        : colors.primaryRoseSoft;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: colors.primaryRose.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: softBg,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    isAppointment
                        ? Icons.event_available_rounded
                        : Icons.favorite_rounded,
                    color: accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.ink,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _MetaBadge(
                            icon: isAppointment
                                ? Icons.schedule_rounded
                                : Icons.auto_awesome_rounded,
                            label: isAppointment
                                ? DateFormat('HH:mm').format(event.occurrenceAt)
                                : (event.recurrence == CalendarRecurrence.yearly
                                      ? 'Hằng năm'
                                      : 'Ngày quan trọng'),
                            color: accent,
                          ),
                          if (event.location?.trim().isNotEmpty == true)
                            _MetaBadge(
                              icon: Icons.location_on_outlined,
                              label: event.location!.trim(),
                              color: colors.inkMuted,
                            ),
                          if (event.reminderEnabled)
                            _MetaBadge(
                              icon: Icons.notifications_active_outlined,
                              label: _reminderLabel(
                                event.reminderMinutesBefore,
                              ),
                              color: colors.inkMuted,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (isOpening)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.primaryRose,
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.inkMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _reminderLabel(int minutes) {
    if (minutes == 0) return 'Đúng giờ';
    if (minutes % 10080 == 0) return 'Trước ${minutes ~/ 10080} tuần';
    if (minutes % 1440 == 0) return 'Trước ${minutes ~/ 1440} ngày';
    if (minutes % 60 == 0) return 'Trước ${minutes ~/ 60} giờ';
    return 'Trước $minutes phút';
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyDateCard extends StatelessWidget {
  const _EmptyDateCard({required this.onAddEvent});

  final VoidCallback onAddEvent;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.primaryRoseSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.event_note_rounded,
              size: 26,
              color: colors.primaryRose,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Ngày này chưa có sự kiện',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tạo lịch hẹn hoặc đánh dấu ngày đặc biệt của hai bạn.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: colors.inkMuted,
            ),
          ),
          const SizedBox(height: 14),
          Material(
            color: colors.primaryRoseSoft,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: onAddEvent,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 17,
                      color: colors.primaryRose,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Thêm cho ngày này',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.primaryRose,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
