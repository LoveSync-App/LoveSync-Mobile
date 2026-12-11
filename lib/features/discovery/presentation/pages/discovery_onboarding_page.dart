import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/discovery/data/datasources/discovery_remote_datasource.dart';
import 'package:lovesync_mobile/features/discovery/domain/entities/discovery_models.dart';
import 'package:provider/provider.dart';

class DiscoveryOnboardingPage extends StatefulWidget {
  const DiscoveryOnboardingPage({super.key, this.existingProfile});

  final DiscoveryProfile? existingProfile;

  @override
  State<DiscoveryOnboardingPage> createState() =>
      _DiscoveryOnboardingPageState();
}

class _DiscoveryOnboardingPageState extends State<DiscoveryOnboardingPage> {
  static const int _totalSteps = 4;

  late final DiscoveryRemoteDatasource _datasource;
  final _bioController = TextEditingController();
  final _provinceController = TextEditingController();
  final _imagePicker = ImagePicker();

  int _step = 0;
  bool _isLoadingCatalog = true;
  bool _isSubmitting = false;
  bool _isUploadingPhoto = false;
  bool _isGettingGps = false;

  List<QuizQuestion> _questions = const [];
  List<String> _interestSuggestions = const [];

  String _gender = 'MALE';
  final Set<String> _interestedIn = {'FEMALE'};
  int _birthYear = 2000;
  final List<String> _photos = [];
  final Set<String> _selectedInterests = {};
  final Map<String, QuizAnswerItem> _quizAnswers = {};
  double? _latitude;
  double? _longitude;

  DiscoveryProfile? _savedProfile;

  static const _commonProvinces = [
    'TP. Hồ Chí Minh',
    'Hà Nội',
    'Đà Nẵng',
    'Cần Thơ',
    'Hải Phòng',
    'Bình Dương',
    'Đồng Nai',
    'Khánh Hòa',
    'Lâm Đồng',
  ];

  @override
  void initState() {
    super.initState();
    _datasource = DiscoveryRemoteDatasource(context.read<DioClient>().dio);
    _prefillFromExisting();
    _loadCatalog();
  }

  void _prefillFromExisting() {
    final existing = widget.existingProfile;
    if (existing == null) return;
    _gender = existing.gender;
    _interestedIn
      ..clear()
      ..addAll(
        existing.interestedIn.isEmpty ? ['FEMALE'] : existing.interestedIn,
      );
    _birthYear = existing.birthYear.clamp(1960, 2008);
    _bioController.text = existing.bio;
    _provinceController.text = existing.province;
    _photos
      ..clear()
      ..addAll(existing.photos);
    _selectedInterests
      ..clear()
      ..addAll(existing.interests);
    for (final ans in existing.quizAnswers) {
      _quizAnswers[ans.questionId] = ans;
    }
  }

  Future<void> _loadCatalog() async {
    try {
      final catalog = await _datasource.getQuizQuestions();
      if (!mounted) return;
      setState(() {
        _questions = catalog.questions;
        _interestSuggestions = catalog.interests;
        _isLoadingCatalog = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingCatalog = false);
      _showSnack('Không tải được bộ câu hỏi, vui lòng thử lại.');
    }
  }

  @override
  void dispose() {
    _bioController.dispose();
    _provinceController.dispose();
    super.dispose();
  }

  Future<void> _captureGps() async {
    setState(() => _isGettingGps = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showSnack('Bạn chưa cấp quyền vị trí, có thể nhập Tỉnh/Thành thủ công.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (!mounted) return;
      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
      });
      _showSnack('Đã cập nhật tọa độ GPS để tìm người gần bạn!');
    } catch (_) {
      _showSnack('Không lấy được GPS lúc này, bạn có thể nhập Tỉnh/Thành.');
    } finally {
      if (mounted) setState(() => _isGettingGps = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    if (_photos.length >= 6 || _isUploadingPhoto) return;
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1400,
    );
    if (picked == null) return;

    setState(() => _isUploadingPhoto = true);
    try {
      final url = await _datasource.uploadPhoto(picked.path);
      if (!mounted) return;
      if (url.isNotEmpty) {
        setState(() => _photos.add(url));
      }
    } catch (_) {
      _showSnack('Tải ảnh lên thất bại, vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  bool _validateCurrentStep() {
    if (_step == 0) {
      if (_interestedIn.isEmpty) {
        _showSnack('Hãy chọn ít nhất 1 giới tính bạn muốn tìm.');
        return false;
      }
    } else if (_step == 2) {
      if (_selectedInterests.isEmpty) {
        _showSnack('Hãy chọn ít nhất 1 sở thích để AI hiểu gu của bạn.');
        return false;
      }
    } else if (_step == 3) {
      if (_questions.isNotEmpty && _quizAnswers.length < _questions.length) {
        _showSnack('Hãy trả lời hết các câu hỏi để AI phân tích chính xác nhé!');
        return false;
      }
    }
    return true;
  }

  Future<void> _onNextOrSubmit() async {
    if (!_validateCurrentStep()) return;
    HapticFeedback.selectionClick();

    if (_step < _totalSteps - 1) {
      setState(() => _step++);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final saved = await _datasource.upsertMyProfile(
        gender: _gender,
        interestedIn: _interestedIn.toList(),
        birthYear: _birthYear,
        bio: _bioController.text.trim(),
        photos: _photos,
        interests: _selectedInterests.toList(),
        province: _provinceController.text.trim(),
        preferences:
            widget.existingProfile?.preferences ?? const DiscoveryPreferences(),
        quizAnswers: _quizAnswers.values.toList(),
        latitude: _latitude,
        longitude: _longitude,
      );
      if (!mounted) return;
      setState(() {
        _savedProfile = saved;
        _isSubmitting = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final serverMsg = e.response?.data is Map
          ? (e.response?.data['message']?.toString() ?? '')
          : '';
      _showSnack(
        serverMsg.isNotEmpty
            ? 'Lưu hồ sơ thất bại: $serverMsg'
            : 'Kết nối AI hơi chậm, vui lòng thử bấm lại nhé.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showSnack('Lưu hồ sơ thất bại, vui lòng thử lại.');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_savedProfile != null) {
      return _buildPersonaRevealView(colors, textTheme, isDark);
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
            } else {
              Navigator.of(context).pop(false);
            }
          },
        ),
        title: Text(
          widget.existingProfile != null
              ? 'Chỉnh sửa hồ sơ Tìm bạn'
              : 'Thiết lập hồ sơ AI',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.ink,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_step + 1}/$_totalSteps',
                style: textTheme.labelLarge?.copyWith(
                  color: colors.primaryRose,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (_step + 1) / _totalSteps,
                  minHeight: 6,
                  backgroundColor: colors.primaryRoseSoft,
                  valueColor: AlwaysStoppedAnimation<Color>(colors.primaryRose),
                ),
              ),
            ),
            Expanded(
              child: _isLoadingCatalog
                  ? Center(
                      child: CircularProgressIndicator(
                        color: colors.primaryRose,
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: _buildCurrentStepBody(colors, textTheme, isDark),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: colors.loveGradient,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: isDark
                        ? const []
                        : [
                            BoxShadow(
                              color: colors.primaryRose.withValues(alpha: 0.28),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _isSubmitting ? null : _onNextOrSubmit,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _step < _totalSteps - 1
                                ? 'Tiếp tục'
                                : 'Hoàn tất & Phân tích AI ✨',
                            style: textTheme.titleSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStepBody(
    LoveSyncColors colors,
    TextTheme textTheme,
    bool isDark,
  ) {
    switch (_step) {
      case 0:
        return _buildStepBasicInfo(colors, textTheme);
      case 1:
        return _buildStepPhotosAndBio(colors, textTheme);
      case 2:
        return _buildStepInterests(colors, textTheme);
      default:
        return _buildStepQuiz(colors, textTheme, isDark);
    }
  }

  Widget _buildStepBasicInfo(LoveSyncColors colors, TextTheme textTheme) {
    final currentYear = DateTime.now().year;
    final age = currentYear - _birthYear;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Giới thiệu cơ bản về bạn',
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Thông tin này giúp hệ thống gợi ý những người phù hợp nhất.',
          style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: 22),
        _sectionLabel('Giới tính của bạn', colors, textTheme),
        const SizedBox(height: 10),
        Row(
          children: [
            _choicePill('Nam', _gender == 'MALE', colors, () {
              setState(() => _gender = 'MALE');
            }),
            const SizedBox(width: 10),
            _choicePill('Nữ', _gender == 'FEMALE', colors, () {
              setState(() => _gender = 'FEMALE');
            }),
            const SizedBox(width: 10),
            _choicePill('Khác', _gender == 'OTHER', colors, () {
              setState(() => _gender = 'OTHER');
            }),
          ],
        ),
        const SizedBox(height: 22),
        _sectionLabel('Bạn muốn làm quen với', colors, textTheme),
        const SizedBox(height: 10),
        Row(
          children: [
            _choicePill('Nam', _interestedIn.contains('MALE'), colors, () {
              setState(() => _toggleSet(_interestedIn, 'MALE'));
            }),
            const SizedBox(width: 10),
            _choicePill('Nữ', _interestedIn.contains('FEMALE'), colors, () {
              setState(() => _toggleSet(_interestedIn, 'FEMALE'));
            }),
            const SizedBox(width: 10),
            _choicePill('Khác', _interestedIn.contains('OTHER'), colors, () {
              setState(() => _toggleSet(_interestedIn, 'OTHER'));
            }),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionLabel('Năm sinh', colors, textTheme),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: colors.primaryRoseSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$_birthYear ($age tuổi)',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.primaryRoseDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: _birthYear.toDouble(),
          min: 1970,
          max: (currentYear - 18).toDouble(),
          divisions: (currentYear - 18) - 1970,
          activeColor: colors.primaryRose,
          inactiveColor: colors.primaryRoseSoft,
          onChanged: (v) => setState(() => _birthYear = v.round()),
        ),
        const SizedBox(height: 16),
        _sectionLabel('Khu vực sinh sống', colors, textTheme),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _provinceController,
                style: TextStyle(color: colors.ink),
                decoration: InputDecoration(
                  hintText: 'VD: TP. Hồ Chí Minh',
                  hintStyle: TextStyle(color: colors.inkMuted),
                  filled: true,
                  fillColor: colors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: _latitude != null
                      ? colors.primaryRoseSoft
                      : colors.surface,
                  side: BorderSide(color: colors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _isGettingGps ? null : _captureGps,
                icon: _isGettingGps
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.primaryRose,
                        ),
                      )
                    : Icon(
                        _latitude != null
                            ? Icons.my_location_rounded
                            : Icons.location_searching_rounded,
                        size: 18,
                        color: colors.primaryRose,
                      ),
                label: Text(
                  _latitude != null ? 'Đã có GPS' : 'GPS',
                  style: TextStyle(
                    color: colors.primaryRoseDeep,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _commonProvinces.map((city) {
            final selected = _provinceController.text.trim() == city;
            return ChoiceChip(
              label: Text(city),
              selected: selected,
              selectedColor: colors.primaryRoseSoft,
              backgroundColor: colors.surface,
              side: BorderSide(color: colors.border),
              labelStyle: TextStyle(
                color: selected ? colors.primaryRoseDeep : colors.inkMuted,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              onSelected: (_) => setState(() => _provinceController.text = city),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStepPhotosAndBio(LoveSyncColors colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ảnh nổi bật & Giới thiệu ngắn',
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Thêm tối đa 6 ảnh đẹp nhất để gây ấn tượng ngay từ cái nhìn đầu tiên.',
          style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: 18),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
          ),
          itemCount: (_photos.length + 1).clamp(1, 6),
          itemBuilder: (context, index) {
            if (index < _photos.length) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.network(
                      _photos[index],
                      fit: BoxFit.cover,
                      cacheWidth: 400,
                      errorBuilder: (_, _, _) => Container(
                        color: colors.surfaceWarm,
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: colors.inkMuted,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: () => setState(() => _photos.removeAt(index)),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return GestureDetector(
              onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surfaceWarm,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: colors.border, width: 1.2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isUploadingPhoto)
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: colors.primaryRose,
                        ),
                      )
                    else ...[
                      Icon(
                        Icons.add_photo_alternate_rounded,
                        size: 28,
                        color: colors.primaryRose,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Thêm ảnh',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primaryRoseDeep,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 22),
        _sectionLabel('Đôi dòng về bản thân (Bio)', colors, textTheme),
        const SizedBox(height: 10),
        TextField(
          controller: _bioController,
          maxLines: 4,
          maxLength: 400,
          style: TextStyle(color: colors.ink),
          decoration: InputDecoration(
            hintText:
                'VD: Thích quán cà phê nhỏ yên tĩnh, mê mèo và đang tìm một người cùng đi dạo cuối tuần...',
            hintStyle: TextStyle(color: colors.inkMuted),
            filled: true,
            fillColor: colors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: colors.border),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepInterests(LoveSyncColors colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sở thích & Đam mê của bạn',
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Chọn tối đa 10 thẻ để AI tìm điểm chung và gợi ý câu mở lời tự nhiên.',
          style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _interestSuggestions.map((tag) {
            final selected = _selectedInterests.contains(tag);
            return FilterChip(
              label: Text(tag),
              selected: selected,
              selectedColor: colors.primaryRoseSoft,
              backgroundColor: colors.surface,
              checkmarkColor: colors.primaryRoseDeep,
              side: BorderSide(
                color: selected ? colors.primaryRose : colors.border,
              ),
              shape: const StadiumBorder(),
              labelStyle: TextStyle(
                color: selected ? colors.primaryRoseDeep : colors.ink,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              onSelected: (value) {
                setState(() {
                  if (value) {
                    if (_selectedInterests.length < 10) {
                      _selectedInterests.add(tag);
                    }
                  } else {
                    _selectedInterests.remove(tag);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStepQuiz(
    LoveSyncColors colors,
    TextTheme textTheme,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '6 câu hỏi để AI hiểu gu bạn ✨',
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'AI sẽ dựa vào câu trả lời này để chấm % hợp gu và giải thích lý do kết nối.',
          style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: 18),
        ..._questions.asMap().entries.map((entry) {
          final index = entry.key;
          final q = entry.value;
          final selectedKey = _quizAnswers[q.id]?.answerKey;

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.border),
              boxShadow: isDark
                  ? const []
                  : [
                      BoxShadow(
                        color: colors.ink.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryRoseSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Câu ${index + 1} · ${q.category}',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.primaryRoseDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  q.question,
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...q.options.map((opt) {
                  final isSelected = selectedKey == opt.key;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _quizAnswers[q.id] = QuizAnswerItem(
                            questionId: q.id,
                            answerKey: opt.key,
                            answerText: opt.label,
                          );
                        });
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.primaryRoseSoft
                              : colors.surfaceWarm.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? colors.primaryRose
                                : colors.border,
                            width: isSelected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: isSelected
                                  ? colors.primaryRose
                                  : colors.inkMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                opt.label,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: isSelected
                                      ? colors.primaryRoseDeep
                                      : colors.ink,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPersonaRevealView(
    LoveSyncColors colors,
    TextTheme textTheme,
    bool isDark,
  ) {
    final persona = _savedProfile?.aiPersona;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: colors.loveGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 36,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Chân dung hẹn hò AI của bạn',
                style: textTheme.labelLarge?.copyWith(
                  color: colors.primaryRose,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                persona?.vibeTitle ?? 'Tâm hồn ấm áp & tinh tế',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.surfaceWarm, colors.surface],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colors.border),
                  boxShadow: isDark
                      ? const []
                      : [
                          BoxShadow(
                            color: colors.ink.withValues(alpha: 0.05),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      persona?.vibeSummary ??
                          'Hồ sơ của bạn đã sẵn sàng để kết nối với những người cùng tần số.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: colors.ink,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _personaRow(
                      Icons.favorite_outline_rounded,
                      'Ngôn ngữ yêu thương',
                      persona?.loveLanguage ?? 'Trân trọng thời gian bên nhau',
                      colors,
                      textTheme,
                    ),
                    const SizedBox(height: 10),
                    _personaRow(
                      Icons.chat_bubble_outline_rounded,
                      'Phong cách trò chuyện',
                      persona?.communicationStyle ?? 'Ấm áp & chân thành',
                      colors,
                      textTheme,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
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
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(
                      'Bắt đầu khám phá ngay',
                      style: textTheme.titleSmall?.copyWith(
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
      ),
    );
  }

  Widget _personaRow(
    IconData icon,
    String label,
    String value,
    LoveSyncColors colors,
    TextTheme textTheme,
  ) {
    return Row(
      children: [
        Icon(icon, size: 18, color: colors.primaryRose),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label: $value',
            style: textTheme.bodyMedium?.copyWith(
              color: colors.inkMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(
    String text,
    LoveSyncColors colors,
    TextTheme textTheme,
  ) {
    return Text(
      text,
      style: textTheme.titleSmall?.copyWith(
        color: colors.ink,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _choicePill(
    String label,
    bool selected,
    LoveSyncColors colors,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.primaryRoseSoft : colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? colors.primaryRose : colors.border,
              width: selected ? 1.5 : 1,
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

  void _toggleSet(Set<String> target, String value) {
    if (target.contains(value)) {
      if (target.length > 1) target.remove(value);
    } else {
      target.add(value);
    }
  }
}
