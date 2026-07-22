import 'dart:convert';
import 'dart:typed_data';

import 'package:docx_to_text/docx_to_text.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../theme/app_theme.dart';
import '../utils/token_utils.dart';

/// Plain-text extensions we can just utf8-decode directly.
const _plainTextExtensions = {'txt', 'md', 'csv', 'json', 'dart', 'py', 'js'};
const _imageExtensions = {'png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp'};

/// Maps a picked image's extension to the MIME type the vision model needs.
String _mimeTypeFor(String ext) {
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    case 'gif':
      return 'image/gif';
    case 'bmp':
      return 'image/bmp';
    default:
      return 'image/jpeg';
  }
}

class _Attachment {
  final String name;
  final String? content; // null if we couldn't read it as text
  final Uint8List? bytes; // present when we could read raw bytes
  final bool isImage;
  final String? mimeType; // set when isImage, for the vision API call
  final bool wasChunked; // true if a long document was cut to its first chunk
  const _Attachment({
    required this.name,
    required this.content,
    required this.bytes,
    required this.isImage,
    this.mimeType,
    this.wasChunked = false,
  });
}

class ComposeBar extends StatefulWidget {
  final String hint;
  final bool enabled;
  final void Function(
    String text,
    bool useWebSearch, {
    Uint8List? imageBytes,
    String? imageMimeType,
  }) onSubmit;
  final FocusNode? focusNode;

  /// Whether to show the web-search toggle. Only meaningful when the
  /// caller actually forwards `useWebSearch` into a real search call —
  /// the Home screen's hero bar just seeds a prompt, so it hides this.
  final bool showWebSearchToggle;

  const ComposeBar({
    super.key,
    required this.onSubmit,
    this.hint = 'Ask me anything…',
    this.enabled = true,
    this.focusNode,
    this.showWebSearchToggle = false,
  });

  @override
  State<ComposeBar> createState() => _ComposeBarState();
}

class _ComposeBarState extends State<ComposeBar> {
  final _controller = TextEditingController();
  _Attachment? _attachment;
  bool _picking = false;
  bool _webSearchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Reads bytes for the picked file. `withData: true` is required here —
  /// on web there is no filesystem `path` at all (it's always null), so
  /// the old path-only approach silently failed to attach anything when
  /// running as a web build. Reading bytes works on every platform.
  ///
  /// Plain-text files are utf8-decoded directly. PDFs are parsed with
  /// Syncfusion's pure-Dart PDF library and DOCX files are parsed with
  /// docx_to_text. Long documents (>4000 chars) are cut down to their
  /// first ~3500-char chunk — sending a whole long PDF in one message is
  /// exactly what was blowing past Groq's per-minute token limit and
  /// causing the 413 "Request too large" errors.
  ///
  /// Images are compressed (max 1024px on the longest side, JPEG ~70%
  /// quality) before being kept as bytes — this is what actually fixed
  /// the 413s on photos, since raw phone-camera photos are often 3-4MB.
  Future<void> _handlePicked(PlatformFile picked) async {
    final ext = (picked.extension ?? '').toLowerCase();
    final bytes = picked.bytes;
    final isImage = _imageExtensions.contains(ext);

    String? content;
    bool wasChunked = false;
    Uint8List? finalImageBytes;

    if (bytes != null && isImage) {
      try {
        final compressed = await FlutterImageCompress.compressWithList(
          bytes,
          minWidth: 1024,
          minHeight: 1024,
          quality: 70,
          format: CompressFormat.jpeg,
        );
        // Only use the compressed version if it's actually smaller —
        // tiny images can sometimes come back larger after re-encoding.
        finalImageBytes =
            compressed.length < bytes.length ? Uint8List.fromList(compressed) : bytes;
      } catch (_) {
        // If compression fails for any reason (unsupported format, etc.)
        // fall back to the original bytes rather than losing the image.
        finalImageBytes = bytes;
      }
    } else if (bytes != null) {
      try {
        String? extracted;
        if (_plainTextExtensions.contains(ext)) {
          extracted = utf8.decode(bytes, allowMalformed: true);
        } else if (ext == 'pdf') {
          final doc = PdfDocument(inputBytes: bytes);
          final buffer = StringBuffer();
          for (var i = 0; i < doc.pages.count; i++) {
            buffer.writeln(PdfTextExtractor(doc).extractText(startPageIndex: i));
          }
          doc.dispose();
          extracted = buffer.toString().trim();
        } else if (ext == 'docx') {
          extracted = docxToText(bytes).trim();
        }

        if (extracted != null && extracted.isNotEmpty) {
          if (extracted.length > 4000) {
            final chunks = chunkText(extracted, chunkSize: 3500);
            content = '${chunks.first}\n\n'
                '…(truncated — this document is long; showing analysis of '
                'the first section only. Ask me to continue for more.)';
            wasChunked = true;
          } else {
            content = extracted;
          }
        }
      } catch (_) {
        // Corrupt/unsupported file internals — fall back to "unreadable"
        // rather than crashing the attach flow.
        content = null;
      }
    }

    setState(() {
      _attachment = _Attachment(
        name: picked.name,
        content: content,
        bytes: isImage ? finalImageBytes : null,
        isImage: isImage,
        mimeType: isImage ? _mimeTypeFor(ext) : null,
        wasChunked: wasChunked,
      );
    });
  }

  Future<void> _pickFiles() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        withData: true,
        type: FileType.any,
      );
      if (result == null || result.files.isEmpty) return;
      await _handlePicked(result.files.single);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Couldn\'t open that file: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _pickImage() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        withData: true,
        type: FileType.image,
      );
      if (result == null || result.files.isEmpty) return;
      await _handlePicked(result.files.single);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Couldn\'t open that image: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _openAttachMenu() async {
    if (!widget.enabled || _picking) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AttachMenu(),
    );
    if (choice == 'file') {
      await _pickFiles();
    } else if (choice == 'image') {
      await _pickImage();
    }
  }

  void _removeAttachment() => setState(() => _attachment = null);

  void _submit() {
    final text = _controller.text.trim();
    if (!widget.enabled) return;
    if (text.isEmpty && _attachment == null) return;

    final buffer = StringBuffer();
    final att = _attachment;
    if (att != null) {
      if (att.isImage) {
        buffer.writeln('[Attached image "${att.name}"]');
      } else if (att.content != null) {
        buffer.writeln('Attached file "${att.name}":');
        buffer.writeln('```');
        buffer.writeln(att.content);
        buffer.writeln('```');
      } else {
        buffer.writeln(
            '[Attached file "${att.name}" — file type not readable as text; '
            'only the filename is available, not its contents.]');
      }
      buffer.writeln();
    }
    buffer.write(text.isEmpty
        ? (att?.isImage == true
            ? 'What do you see in this image?'
            : 'Please look at the attached file.')
        : text);

    widget.onSubmit(
      buffer.toString(),
      _webSearchOn,
      imageBytes: att?.isImage == true ? att!.bytes : null,
      imageMimeType: att?.isImage == true ? att!.mimeType : null,
    );
    _controller.clear();
    setState(() => _attachment = null);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_attachment != null)
            _AttachmentChip(
              attachment: _attachment!,
              onRemove: _removeAttachment,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.enabled ? _openAttachMenu : null,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    child: _picking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textMuted,
                            ),
                          )
                        : const Icon(Icons.add_circle_outline_rounded,
                            color: AppColors.textMuted, size: 24),
                  ),
                ),
              ),
              if (widget.showWebSearchToggle)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.enabled
                        ? () => setState(() => _webSearchOn = !_webSearchOn)
                        : null,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: _webSearchOn
                            ? AppColors.accentStart.withOpacity(0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _webSearchOn
                              ? AppColors.accentStart
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.public_rounded,
                            size: 16,
                            color: _webSearchOn
                                ? AppColors.accentStart
                                : AppColors.textMuted,
                          ),
                          if (_webSearchOn) ...[
                            const SizedBox(width: 5),
                            const Text(
                              'Search',
                              style: TextStyle(
                                color: AppColors.accentStart,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: widget.focusNode,
                  enabled: widget.enabled,
                  maxLines: 5,
                  minLines: 1,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submit(),
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: const TextStyle(color: AppColors.textMuted),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.enabled ? _submit : null,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: widget.enabled ? AppColors.accentGradient : null,
                      color: widget.enabled ? null : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.arrow_upward_rounded,
                        color: Colors.white, size: 22),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The bottom sheet that opens from the "+" button — a short, clearly
/// labeled list of actions instead of jumping straight into a picker.
class _AttachMenu extends StatelessWidget {
  const _AttachMenu();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              _MenuTile(
                icon: Icons.image_rounded,
                label: 'Photos',
                subtitle: 'Attach an image from your gallery',
                onTap: () => Navigator.of(context).pop('image'),
              ),
              const _MenuDivider(),
              _MenuTile(
                icon: Icons.attach_file_rounded,
                label: 'Files',
                subtitle: 'Attach a document, code, or text file',
                onTap: () => Navigator.of(context).pop('file'),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Divider(height: 1, color: AppColors.border),
      );
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.accentStart.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.accentStart, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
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

class _AttachmentChip extends StatelessWidget {
  final _Attachment attachment;
  final VoidCallback onRemove;
  const _AttachmentChip({required this.attachment, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final readable = attachment.content != null;
    if (attachment.isImage && attachment.bytes != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                attachment.bytes!,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              top: -6,
              right: -6,
              child: InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppColors.textPrimary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded,
                      size: 13, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              readable ? Icons.description_rounded : Icons.attach_file_rounded,
              size: 16,
              color: readable ? AppColors.accentStart : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                attachment.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (!readable) ...[
              const SizedBox(width: 4),
              const Text(
                '(not readable)',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
            ],
            const SizedBox(width: 6),
            InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(Icons.close_rounded,
                    size: 15, color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
