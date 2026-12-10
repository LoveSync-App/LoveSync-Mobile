import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/calendar/domain/entities/calendar_event.dart';
import 'package:lovesync_mobile/features/calendar/domain/usecases/create_calendar_event.dart';
import 'package:lovesync_mobile/features/calendar/domain/usecases/delete_calendar_event.dart';
import 'package:lovesync_mobile/features/calendar/domain/usecases/update_calendar_event.dart';

class CalendarEventFormPage extends StatefulWidget {
  const CalendarEventFormPage({
    super.key,
    required this.createCalendarEvent,
    required this.updateCalendarEvent,
    required this.deleteCalendarEvent,
    this.event,
    this.initialDate,
  });

  final CreateCalendarEvent createCalendarEvent;
  final UpdateCalendarEvent updateCalendarEvent;
  final DeleteCalendarEvent deleteCalendarEvent;
  final CalendarEvent? event;
  final DateTime? initialDate;

  @override
  State<CalendarEventFormPage> createState() => _CalendarEventFormPageState();
}

class _CalendarEventFormPageState extends State<CalendarEventFormPage> {
  static const List<int> _reminderPresets = [0, 30, 60, 1440, 10080];
  static const List<(int, String)> _reminderOptions = [
    (0, 'Đúng giờ'),
    (30, '30 phút'),
    (60, '1 giờ'),
    (1440, '1 ngày'),
    (10080, '1 tuần'),
    (-1, 'Tùy chỉnh'),
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _customReminderController;

  late CalendarEventType _type;
  late CalendarRecurrence _recurrence;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late bool _reminderEnabled;
  late int _selectedReminder;
  bool _isSaving = false;
  bool _isDeleting = false;

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    final initialDate =
        event?.occurrenceAt ??
        widget.initialDate ??
        DateTime.now().add(const Duration(hours: 1));
    final reminderMinutes = event?.reminderMinutesBefore ?? 1440;

    _titleController = TextEditingController(text: event?.title ?? '');
    _descriptionController = TextEditingController(
      text: event?.description ?? '',
    );
    _locationController = TextEditingController(text: event?.location ?? '');
    _customReminderController = TextEditingController(
      text: _reminderPresets.contains(reminderMinutes)
          ? ''
          : reminderMinutes.toString(),
    );
    _type = event?.type ?? CalendarEventType.appointment;
    _recurrence = event?.recurrence ?? CalendarRecurrence.none;
    _selectedDate = DateTime(
      initialDate.year,
      initialDate.month,
      initialDate.day,
    );
    _selectedTime = TimeOfDay.fromDateTime(initialDate);
    _reminderEnabled = event?.reminderEnabled ?? true;
    _selectedReminder = _reminderPresets.contains(reminderMinutes)
        ? reminderMinutes
        : -1;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _customReminderController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final colors = context.loveColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      locale: const Locale('vi', 'VN'),
      builder: (context, child) {
        final base = Theme.of(context);
        return Theme(
          data: base.copyWith(
            colorScheme: isDark
                ? ColorScheme.dark(
                    primary: colors.primaryRose,
                    onPrimary: Colors.white,
                    surface: colors.surface,
                    onSurface: colors.ink,
                  )
                : ColorScheme.light(
                    primary: colors.primaryRose,
                    onPrimary: Colors.white,
                    surface: colors.surface,
                    onSurface: colors.ink,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (date != null && mounted) setState(() => _selectedDate = date);
  }

  Future<void> _pickTime() async {
    final colors = context.loveColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        final base = Theme.of(context);
        return Theme(
          data: base.copyWith(
            colorScheme: isDark
                ? ColorScheme.dark(
                    primary: colors.primaryRose,
                    onPrimary: Colors.white,
                    surface: colors.surface,
                    onSurface: colors.ink,
                  )
                : ColorScheme.light(
                    primary: colors.primaryRose,
                    onPrimary: Colors.white,
                    surface: colors.surface,
                    onSurface: colors.ink,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (time != null && mounted) setState(() => _selectedTime = time);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    final reminderMinutes = !_reminderEnabled
        ? (_selectedReminder == -1 ? 1440 : _selectedReminder)
        : _selectedReminder == -1
        ? int.parse(_customReminderController.text.trim())
        : _selectedReminder;
    final startsAt = _type == CalendarEventType.importantDate
        ? DateTime(
            _recurrence == CalendarRecurrence.yearly && _isEditing
                ? widget.event!.startsAt.year
                : _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
          )
        : DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
            _selectedTime.hour,
            _selectedTime.minute,
          );
    final location = _locationController.text.trim();
    final input = CalendarEventInput(
      type: _type,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      startsAt: startsAt,
      location:
          _type == CalendarEventType.appointment &&
              (location.isNotEmpty || _isEditing)
          ? location
          : null,
      recurrence: _type == CalendarEventType.appointment
          ? CalendarRecurrence.none
          : _recurrence,
      reminderEnabled: _reminderEnabled,
      reminderMinutesBefore: reminderMinutes,
    );

    setState(() => _isSaving = true);
    try {
      if (_isEditing) {
        await widget.updateCalendarEvent(widget.event!.id, input);
      } else {
        await widget.createCalendarEvent(input);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on DioException catch (error) {
      if (!mounted) return;
      _showError(_errorMessage(error));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    if (!_isEditing || _isDeleting) return;
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Text(
          'Xóa sự kiện?',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Sự kiện sẽ bị xóa với cả hai thành viên và không thể khôi phục.',
          style: textTheme.bodyMedium?.copyWith(
            color: colors.inkMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Giữ lại',
              style: TextStyle(
                color: colors.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: colors.dangerCrimson,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await widget.deleteCalendarEvent(widget.event!.id);
      if (mounted) Navigator.of(context).pop(true);
    } on DioException catch (error) {
      if (mounted) _showError(_errorMessage(error));
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isImportant = _type == CalendarEventType.importantDate;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
        ),
        title: Text(
          _isEditing
              ? (isImportant ? 'Ngày đặc biệt' : 'Chi tiết lịch hẹn')
              : 'Sự kiện mới',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.ink,
          ),
        ),
        actions: [
          if (_isEditing)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                onPressed: _isDeleting || _isSaving ? null : _delete,
                style: IconButton.styleFrom(
                  backgroundColor: colors.dangerCrimson.withValues(alpha: 0.12),
                  foregroundColor: colors.dangerCrimson,
                ),
                icon: _isDeleting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.dangerCrimson,
                        ),
                      )
                    : const Icon(Icons.delete_outline_rounded, size: 20),
                tooltip: 'Xóa sự kiện',
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // Type selector pill
              _buildTypeSelector(colors),
              const SizedBox(height: 16),

              // Bento Card 1: Main info
              _BentoFormCard(
                colors: colors,
                isDark: isDark,
                title: 'Thông tin sự kiện',
                child: Column(
                  children: [
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: _inputDecoration(
                        colors: colors,
                        label: 'Tiêu đề',
                        icon: Icons.edit_rounded,
                        hint: isImportant
                            ? 'Kỷ niệm 1 năm yêu nhau'
                            : 'Ăn tối cùng nhau',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Vui lòng nhập tiêu đề'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      minLines: 2,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(color: colors.ink),
                      decoration: _inputDecoration(
                        colors: colors,
                        label: 'Ghi chú (không bắt buộc)',
                        icon: Icons.notes_rounded,
                        hint: 'Thêm một vài chi tiết...',
                      ),
                    ),
                    if (!isImportant) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _locationController,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(color: colors.ink),
                        decoration: _inputDecoration(
                          colors: colors,
                          label: 'Địa điểm (không bắt buộc)',
                          icon: Icons.location_on_outlined,
                          hint: 'Quán quen, rạp phim...',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Bento Card 2: Date, time & recurrence
              _BentoFormCard(
                colors: colors,
                isDark: isDark,
                title: isImportant ? 'Thời gian & Lặp lại' : 'Thời gian',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _PickerTile(
                            icon: Icons.calendar_month_rounded,
                            label: 'Ngày',
                            value: DateFormat('dd/MM/yyyy').format(
                              _selectedDate,
                            ),
                            onTap: _pickDate,
                          ),
                        ),
                        if (!isImportant) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PickerTile(
                              icon: Icons.schedule_rounded,
                              label: 'Giờ',
                              value: _selectedTime.format(context),
                              onTap: _pickTime,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (isImportant) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Chu kỳ lặp lại',
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _ChoicePill(
                              label: 'Không lặp',
                              selected: _recurrence == CalendarRecurrence.none,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(
                                  () => _recurrence = CalendarRecurrence.none,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ChoicePill(
                              label: 'Lặp hằng năm',
                              icon: Icons.repeat_rounded,
                              selected:
                                  _recurrence == CalendarRecurrence.yearly,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(
                                  () => _recurrence = CalendarRecurrence.yearly,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Bento Card 3: Reminders
              _BentoFormCard(
                colors: colors,
                isDark: isDark,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: colors.primaryRoseSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.notifications_active_rounded,
                            color: colors.primaryRose,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nhắc lịch',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colors.ink,
                                ),
                              ),
                              Text(
                                'Gửi thông báo đến cả hai bạn',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: _reminderEnabled,
                          activeThumbColor: colors.primaryRose,
                          activeTrackColor: colors.primaryRoseSoft,
                          onChanged: (value) {
                            HapticFeedback.selectionClick();
                            setState(() => _reminderEnabled = value);
                          },
                        ),
                      ],
                    ),
                    if (_reminderEnabled) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Nhắc trước',
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _reminderOptions.map((option) {
                          final (minutes, label) = option;
                          final selected = _selectedReminder == minutes;
                          return _ReminderChip(
                            label: label,
                            selected: selected,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedReminder = minutes);
                            },
                          );
                        }).toList(),
                      ),
                      if (_selectedReminder == -1) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _customReminderController,
                          keyboardType: TextInputType.number,
                          style: TextStyle(color: colors.ink),
                          decoration: _inputDecoration(
                            colors: colors,
                            label: 'Số phút trước sự kiện',
                            icon: Icons.timer_outlined,
                            hint: '0 - 525600',
                          ),
                          validator: (value) {
                            if (!_reminderEnabled || _selectedReminder != -1) {
                              return null;
                            }
                            final minutes = int.tryParse(value?.trim() ?? '');
                            if (minutes == null ||
                                minutes < 0 ||
                                minutes > 525600) {
                              return 'Nhập số phút từ 0 đến 525600';
                            }
                            return null;
                          },
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Primary Gradient CTA
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: (_isSaving || _isDeleting)
                      ? null
                      : colors.loveGradient,
                  color: (_isSaving || _isDeleting) ? colors.surfaceWarm : null,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: isDark || _isSaving || _isDeleting
                      ? const []
                      : [
                          BoxShadow(
                            color: colors.primaryRose.withValues(alpha: 0.3),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: _isSaving || _isDeleting ? null : _save,
                    child: SizedBox(
                      height: 54,
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isSaving)
                              const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            else
                              const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            const SizedBox(width: 8),
                            Text(
                              _isSaving
                                  ? 'Đang lưu...'
                                  : _isEditing
                                  ? 'Lưu thay đổi'
                                  : 'Tạo sự kiện',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildTypeSelector(LoveSyncColors colors) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TypeTabButton(
              icon: Icons.event_available_rounded,
              label: 'Lịch hẹn',
              selected: _type == CalendarEventType.appointment,
              onTap: () {
                if (_type != CalendarEventType.appointment) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _type = CalendarEventType.appointment;
                    _recurrence = CalendarRecurrence.none;
                  });
                }
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _TypeTabButton(
              icon: Icons.favorite_rounded,
              label: 'Ngày quan trọng',
              selected: _type == CalendarEventType.importantDate,
              onTap: () {
                if (_type != CalendarEventType.importantDate) {
                  HapticFeedback.selectionClick();
                  setState(() => _type = CalendarEventType.importantDate);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required LoveSyncColors colors,
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: colors.inkMuted, fontSize: 13),
      hintStyle: TextStyle(
        color: colors.inkMuted.withValues(alpha: 0.65),
        fontSize: 14,
      ),
      prefixIcon: Icon(icon, color: colors.primaryRose, size: 20),
      filled: true,
      fillColor: colors.surfaceWarm,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.border.withValues(alpha: 0.8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.primaryRose, width: 1.5),
      ),
    );
  }

  String _errorMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map) {
      final message = data['message'] ?? data['error'];
      if (message != null) return message.toString();
    }
    return 'Không thể lưu thay đổi. Vui lòng thử lại.';
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

class _BentoFormCard extends StatelessWidget {
  const _BentoFormCard({
    required this.colors,
    required this.isDark,
    required this.child,
    this.title,
  });

  final LoveSyncColors colors;
  final bool isDark;
  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class _TypeTabButton extends StatelessWidget {
  const _TypeTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          decoration: BoxDecoration(
            gradient: selected ? colors.loveGradient : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : colors.inkMuted,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : colors.inkMuted,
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

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? colors.primaryRoseSoft : colors.surfaceWarm,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.primaryRose : colors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? colors.primaryRose : colors.inkMuted,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? colors.primaryRose : colors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderChip extends StatelessWidget {
  const _ReminderChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? colors.primaryRoseSoft : colors.surfaceWarm,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? colors.primaryRose : colors.border,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? colors.primaryRose : colors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    return Material(
      color: colors.surfaceWarm,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.primaryRoseSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: colors.primaryRose, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: colors.inkMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: colors.ink,
                      ),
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
