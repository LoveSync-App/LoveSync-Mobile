import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/memory/data/datasources/memory_remote_datasource.dart';
import 'package:lovesync_mobile/features/memory/data/repositories/memory_repository_impl.dart';
import 'package:lovesync_mobile/features/memory/domain/usecases/post_create_memory.dart';
import 'package:lovesync_mobile/shared/upload/data/datasources/upload_remote_datasource.dart';
import 'package:lovesync_mobile/shared/upload/data/repositories/upload_repositoty_impl.dart';
import 'package:lovesync_mobile/shared/upload/domain/usecases/upload_file.dart';
import 'package:provider/provider.dart';

class ShareMemorySheet extends StatefulWidget {
  const ShareMemorySheet({
    super.key,
    required this.initialImage,
    required this.capturedAt,
    this.isPage = false,
    this.onRetake,
  });

  final File initialImage;
  final DateTime capturedAt;
  final bool isPage;
  final Future<void> Function()? onRetake;

  @override
  State<ShareMemorySheet> createState() => _ShareMemorySheetState();
}

class _ShareMemorySheetState extends State<ShareMemorySheet> {
  late final PostCreateMemory _postCreateMemory;
  late final UploadFile _uploadFile;
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _contentController = TextEditingController();

  File? _selectedImage;
  DateTime? _capturedAt;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedImage = widget.initialImage;
    _capturedAt = widget.capturedAt;
    _postCreateMemory = PostCreateMemory(
      MemoryRepositoryImpl(
        MemoryRemoteDatasource(context.read<DioClient>().dio),
      ),
    );
    _uploadFile = UploadFile(
      UploadRepositotyImpl(
        UploadRemoteDatasource(context.read<DioClient>().dio),
      ),
    );
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isLoading) return;
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1440,
      );
      if (pickedFile == null || !mounted) return;

      setState(() {
        _selectedImage = File(pickedFile.path);
        _capturedAt = DateTime.now();
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        source == ImageSource.camera
            ? 'Không thể mở camera. Hãy kiểm tra quyền camera.'
            : 'Không thể chọn hình ảnh.',
      );
    }
  }

  Future<void> _showImageSourcePicker() async {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Đổi ảnh kỷ niệm',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _SourceButton(
                      colors: colors,
                      icon: Icons.camera_alt_outlined,
                      label: 'Chụp ngay',
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _pickImage(ImageSource.camera);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SourceButton(
                      colors: colors,
                      icon: Icons.photo_library_outlined,
                      label: 'Chọn ảnh',
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _pickImage(ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createMemory() async {
    if (_isLoading) return;

    final image = _selectedImage;
    final capturedAt = _capturedAt;
    final content = _contentController.text.trim();

    if (image == null || capturedAt == null || !image.existsSync()) {
      _showMessage('Hãy chụp hoặc chọn một hình ảnh trước.');
      return;
    }
    if (content.isEmpty) {
      _showMessage('Hãy viết vài dòng về khoảnh khắc này.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final imageUrl = await _uploadFile(image);
      await _postCreateMemory(
        fileUrl: imageUrl,
        description: content,
        time: capturedAt,
      );

      if (mounted) Navigator.pop(context, true);
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      final serverMessage = data is Map
          ? (data['message'] ?? data['error'])?.toString()
          : null;
      _showMessage(serverMessage ?? 'Không thể chia sẻ kỷ niệm lúc này.');
    } catch (_) {
      if (mounted) _showMessage('Không thể chia sẻ kỷ niệm lúc này.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colors.background,
      borderRadius: widget.isPage
          ? BorderRadius.zero
          : const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              32 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.isPage)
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
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.pop(context),
                      icon: Icon(
                        widget.isPage
                            ? Icons.arrow_back_rounded
                            : Icons.close_rounded,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Lưu khoảnh khắc',
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 12),
                _buildImageCard(colors, textTheme),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: colors.border),
                  ),
                  child: TextField(
                    controller: _contentController,
                    maxLines: 5,
                    minLines: 3,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      counterText: '',
                      hintText:
                          'Điều gì khiến khoảnh khắc này trở nên đáng nhớ?',
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: colors.loveGradient,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: FilledButton.icon(
                    onPressed: _isLoading ? null : _createMemory,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                    ),
                    icon: const Icon(Icons.favorite_rounded, size: 18),
                    label: const Text('Chia sẻ ngay'),
                  ),
                ),
              ],
            ),
          ),
          if (_isLoading)
            Positioned.fill(
              child: ColoredBox(
                color: colors.background.withValues(alpha: 0.72),
                child: Center(
                  child: CircularProgressIndicator(color: colors.primaryRose),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageCard(LoveSyncColors colors, TextTheme textTheme) {
    final image = _selectedImage;
    return GestureDetector(
      onTap: _showImageSourcePicker,
      child: Container(
        width: double.infinity,
        height: 290,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: colors.border),
        ),
        child: image == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.primaryRoseSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add_a_photo_outlined,
                      size: 36,
                      color: colors.primaryRose,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Chụp hoặc chọn khoảnh khắc',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Thời gian sẽ được lưu tự động',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                ],
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(image, fit: BoxFit.cover, cacheWidth: 900),
                  if (_capturedAt != null)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.56),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              DateFormat(
                                'HH:mm · dd/MM/yyyy',
                              ).format(_capturedAt!),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: widget.onRetake ?? _showImageSourcePicker,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.refresh_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.onRetake == null
                                    ? 'Đổi ảnh'
                                    : 'Chụp lại',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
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
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({
    required this.colors,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final LoveSyncColors colors;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 18),
        foregroundColor: colors.primaryRoseDeep,
        side: BorderSide(color: colors.border),
        backgroundColor: colors.surfaceWarm,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 28, color: colors.primaryRose),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
