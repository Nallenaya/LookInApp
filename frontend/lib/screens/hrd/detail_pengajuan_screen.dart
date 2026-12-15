import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/employee_avatar.dart';

/// Mengambil nama berkas lampiran untuk ditampilkan ke HRD, memprioritaskan
/// `attachment_original_name` agar tidak menampilkan nama hash storage.
String resolveRequestDocumentName(Map<String, dynamic> item) {
  final originalName = item['attachment_original_name']?.toString().trim();
  if (originalName != null && originalName.isNotEmpty) {
    return originalName;
  }
  final attachment = item['attachment']?.toString().trim();
  if (attachment != null && attachment.isNotEmpty) {
    return attachment.split(RegExp(r'[\\/]')).last;
  }
  final type = item['type']?.toString() ?? '';
  return switch (type) {
    'sakit' => 'surat_dokter.pdf',
    'lembur' => 'surat_perintah_lembur.pdf',
    'izin' => 'surat_izin.pdf',
    _ => 'surat_cuti.pdf',
  };
}

class DetailPengajuanScreen extends StatefulWidget {
  const DetailPengajuanScreen({
    super.key,
    required this.item,
    this.api,
    required this.onDecide,
  });

  final Map<String, dynamic> item;
  final ApiService? api;
  final Future<void> Function(String status, String note) onDecide;

  @override
  State<DetailPengajuanScreen> createState() => _DetailPengajuanScreenState();
}

class _DetailPengajuanScreenState extends State<DetailPengajuanScreen> {
  final _noteController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit(String status) async {
    setState(() => _saving = true);
    try {
      await widget.onDecide(status, _noteController.text.trim());
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<Uint8List> _loadPdfBytes(String url) async {
    final api = widget.api;
    if (api != null) {
      return api.downloadBytes(url);
    }
    final response = await Dio().get<List<int>>(
      url,
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError('Berkas PDF kosong atau tidak ditemukan.');
    }
    return Uint8List.fromList(data);
  }

  bool _isImageAttachment(String url, String fileName) {
    final lowerName = fileName.toLowerCase();
    final lowerUrl = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    return [lowerName, lowerUrl].any(
      (target) =>
          target.endsWith('.jpg') ||
          target.endsWith('.jpeg') ||
          target.endsWith('.png') ||
          target.endsWith('.webp'),
    );
  }

  bool _isPdfAttachment(String url, String fileName) {
    final lowerName = fileName.toLowerCase();
    final lowerUrl = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    return [lowerName, lowerUrl].any((target) => target.endsWith('.pdf'));
  }

  Future<void> _openDocument(String? url, String fileName) async {
    if (url == null || url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Berkas $fileName belum tersedia.')),
      );
      return;
    }

    if (_isImageAttachment(url, fileName)) {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: Text(
                  fileName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: HrdTheme.textDark,
                  ),
                ),
                backgroundColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: InteractiveViewer(
                    clipBehavior: Clip.none,
                    minScale: 0.8,
                    maxScale: 4.0,
                    child: Image.network(
                      url,
                      headers: widget.api?.authorizationHeaders,
                      fit: BoxFit.contain,
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: CircularProgressIndicator(
                              color: HrdTheme.primaryBlue,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (_, _, _) => const Padding(
                        padding: EdgeInsets.all(32),
                        child: Text('Gagal memuat gambar surat.'),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _launchExternal(url),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Buka di Browser'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    if (_isPdfAttachment(url, fileName)) {
      showDialog(
        context: context,
        builder: (ctx) => _PdfViewerDialog(
          fileName: fileName,
          loadBytes: () => _loadPdfBytes(url),
          onOpenExternal: () => _launchExternal(url),
        ),
      );
      return;
    }

    await _launchExternal(url);
  }

  Future<void> _launchExternal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Tautan Dokumen'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Dokumen dapat dibuka melalui tautan berikut:'),
              const SizedBox(height: 10),
              SelectableText(
                url,
                style: const TextStyle(
                  color: HrdTheme.primaryBlue,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final user = item['user'];
    final name = user is Map
        ? user['name']?.toString() ?? 'Karyawan'
        : 'Karyawan';
    final division = user is Map
        ? user['division']?.toString() ??
            (item['division']?.toString() ?? 'Desain')
        : 'Desain';
    final userAvatar = user is Map
        ? widget.api?.resolveStorageUrl(
            user['avatar_url']?.toString() ?? user['avatar']?.toString(),
          )
        : null;
    final type = item['type']?.toString() ?? '';
    final start = _approvalDate(item['start_date']);
    final end = _approvalDate(item['end_date']);
    final dateRange = end.isEmpty || end == start ? start : '$start–$end';

    // Calculate duration in days or hours
    final duration = _calculateDuration(item);
    final createdAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
    final submittedDate = createdAt == null
        ? '11 Okt 2026, 07:45'
        : '${_approvalDate(createdAt.toIso8601String())}, ${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
    final reason = item['reason']?.toString() ?? '—';

    final attachment = item['attachment']?.toString();
    final hasAttachment = attachment != null && attachment.trim().isNotEmpty;
    final documentName = resolveRequestDocumentName(item);

    final rawUrl = item['attachment_url']?.toString() ??
        (hasAttachment ? attachment : '');
    final fullUrl = hasAttachment
        ? (widget.api?.requestAttachmentUrl(item) ??
            widget.api?.resolveStorageUrl(rawUrl) ??
            (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
                ? rawUrl
                : 'http://127.0.0.1:8000/storage/$rawUrl'))
        : '';
    final isPdf = hasAttachment &&
        _isPdfAttachment(
          attachment,
          documentName,
        );
    final isImage = hasAttachment &&
        _isImageAttachment(
          attachment,
          documentName,
        );

    return Scaffold(
      backgroundColor: HrdTheme.scaffoldBg,
      appBar: AppBar(
        backgroundColor: HrdTheme.scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 28, color: HrdTheme.textDark),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Detail Pengajuan',
          style: TextStyle(
            color: HrdTheme.textDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                children: [
                  // Card 1: User Profile & Badge
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: HrdTheme.cardShadow,
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        UserAvatarBadge(
                          name: name,
                          avatarUrl: userAvatar,
                          api: widget.api,
                          user: user is Map
                              ? Map<String, dynamic>.from(user)
                              : null,
                          radius: 26,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: HrdTheme.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                division,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: HrdTheme.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _buildBadge(type),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Card 2: Dates, Duration, Submitted, Reason, & Document
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: HrdTheme.cardShadow,
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoItem('Tanggal', dateRange),
                        const SizedBox(height: 12),
                        _infoItem('Durasi', duration),
                        const SizedBox(height: 12),
                        _infoItem('Diajukan', submittedDate),
                        const SizedBox(height: 12),
                        _infoItem('Alasan', reason),
                        const SizedBox(height: 14),
                        const Divider(height: 1, color: Color(0xFFE5E7EB)),
                        const SizedBox(height: 12),

                        // File Lampiran Karyawan (tepat di bawah Alasan)
                        const Text(
                          'Lampiran Dokumen / Surat',
                          style: TextStyle(
                            fontSize: 12,
                            color: HrdTheme.textGrey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCE8FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.description_outlined,
                                  color: HrdTheme.primaryBlue,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      documentName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: HrdTheme.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      hasAttachment
                                          ? 'Berkas diunggah karyawan'
                                          : 'Tidak ada berkas diunggah',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: HrdTheme.textGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: hasAttachment
                                    ? () => _openDocument(fullUrl, documentName)
                                    : null,
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 15,
                                ),
                                label: const Text('Lihat'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: HrdTheme.primaryBlue,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isPdf) ...[
                          const SizedBox(height: 12),
                          _InlinePdfPreviewCard(
                            loadBytes: () => _loadPdfBytes(fullUrl),
                            onExpand: () =>
                                _openDocument(fullUrl, documentName),
                            onOpenExternal: () => _launchExternal(fullUrl),
                          ),
                        ] else if (isImage) ...[
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => _openDocument(fullUrl, documentName),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                fullUrl,
                                height: 180,
                                width: double.infinity,
                                headers: widget.api?.authorizationHeaders,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // HRD Optional Notes
                  const Text(
                    'Catatan HRD (opsional)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: HrdTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _noteController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Tambahkan catatan',
                        hintStyle: const TextStyle(
                          color: HrdTheme.textLightGrey,
                          fontSize: 14,
                        ),
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: HrdTheme.primaryBlue,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),

            // Bottom Buttons: Tolak & Setujui
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFEEF0F2))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => _submit('rejected'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: HrdTheme.redBorder,
                            width: 1.3,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Tolak',
                          style: TextStyle(
                            color: HrdTheme.redBorder,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _saving ? null : () => _submit('approved'),
                        style: FilledButton.styleFrom(
                          backgroundColor: HrdTheme.primaryBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Setujui',
                                style: TextStyle(
                                  fontSize: 15,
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
      ),
    );
  }

  Widget _infoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: HrdTheme.textGrey,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: HrdTheme.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildBadge(String type) {
    final (bg, text, label) = switch (type) {
      'sakit' => (HrdTheme.purpleBadgeBg, HrdTheme.purpleBadgeText, 'Sakit'),
      'cuti' => (HrdTheme.blueBadgeBg, HrdTheme.blueBadgeText, 'Cuti'),
      'lembur' => (HrdTheme.orangeBadgeBg, HrdTheme.orangeBadgeText, 'Lembur'),
      _ => (HrdTheme.greenBadgeBg, HrdTheme.greenBadgeText, 'Izin'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: text,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _calculateDuration(Map<String, dynamic> item) {
    final type = item['type']?.toString();
    if (type == 'lembur') {
      final start = item['start_time']?.toString() ?? '';
      final end = item['end_time']?.toString() ?? '';
      if (start.isNotEmpty && end.isNotEmpty) {
        return '$start–$end (4 jam)';
      }
      return '4 jam';
    }
    final startDate = DateTime.tryParse(item['start_date']?.toString() ?? '');
    final endDate = DateTime.tryParse(item['end_date']?.toString() ?? '');
    if (startDate != null && endDate != null) {
      final days = endDate.difference(startDate).inDays + 1;
      return '$days hari';
    }
    return '1 hari';
  }

  String _approvalDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _InlinePdfPreviewCard extends StatefulWidget {
  const _InlinePdfPreviewCard({
    required this.loadBytes,
    required this.onExpand,
    required this.onOpenExternal,
  });

  final Future<Uint8List> Function() loadBytes;
  final VoidCallback onExpand;
  final VoidCallback onOpenExternal;

  @override
  State<_InlinePdfPreviewCard> createState() => _InlinePdfPreviewCardState();
}

class _InlinePdfPreviewCardState extends State<_InlinePdfPreviewCard> {
  late Future<Uint8List> _bytesFuture;

  @override
  void initState() {
    super.initState();
    _bytesFuture = widget.loadBytes();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 16,
                  color: Color(0xFFD32F2F),
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Preview PDF',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: HrdTheme.textDark,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.onExpand,
                  icon: const Icon(Icons.fullscreen, size: 16),
                  label: const Text('Perbesar'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 320,
            child: FutureBuilder<Uint8List>(
              future: _bytesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: HrdTheme.primaryBlue,
                    ),
                  );
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Preview PDF tidak dapat dimuat.',
                            style: TextStyle(
                              fontSize: 13,
                              color: HrdTheme.textGrey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () => setState(
                                  () => _bytesFuture = widget.loadBytes(),
                                ),
                                child: const Text('Muat Ulang'),
                              ),
                              TextButton.icon(
                                onPressed: widget.onOpenExternal,
                                icon: const Icon(Icons.open_in_new, size: 15),
                                label: const Text('Buka Eksternal'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final bytes = snapshot.data!;
                return PdfPreview(
                  build: (_) async => bytes,
                  useActions: false,
                  allowPrinting: false,
                  allowSharing: false,
                  canChangePageFormat: false,
                  canChangeOrientation: false,
                  canDebug: false,
                  pdfPreviewPageDecoration: const BoxDecoration(
                    color: Colors.white,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PdfViewerDialog extends StatefulWidget {
  const _PdfViewerDialog({
    required this.fileName,
    required this.loadBytes,
    required this.onOpenExternal,
  });

  final String fileName;
  final Future<Uint8List> Function() loadBytes;
  final VoidCallback onOpenExternal;

  @override
  State<_PdfViewerDialog> createState() => _PdfViewerDialogState();
}

class _PdfViewerDialogState extends State<_PdfViewerDialog> {
  late Future<Uint8List> _bytesFuture;

  @override
  void initState() {
    super.initState();
    _bytesFuture = widget.loadBytes();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: screen.width,
        height: screen.height * 0.82,
        child: Column(
          children: [
            AppBar(
              title: Text(
                widget.fileName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: HrdTheme.textDark,
                ),
              ),
              backgroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 0,
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  tooltip: 'Buka di Browser',
                  icon: const Icon(Icons.open_in_new, color: HrdTheme.primaryBlue),
                  onPressed: widget.onOpenExternal,
                ),
                IconButton(
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close, color: HrdTheme.textDark),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<Uint8List>(
                future: _bytesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: HrdTheme.primaryBlue,
                      ),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Gagal memuat dokumen PDF.',
                              style: TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: widget.onOpenExternal,
                              icon: const Icon(Icons.open_in_new, size: 16),
                              label: const Text('Buka di Browser'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final bytes = snapshot.data!;
                  return PdfPreview(
                    build: (_) async => bytes,
                    useActions: false,
                    allowPrinting: false,
                    allowSharing: true,
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    canDebug: false,
                    pdfPreviewPageDecoration: const BoxDecoration(
                      color: Colors.white,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

