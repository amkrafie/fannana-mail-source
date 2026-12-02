import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tmail_ui_user/features/drive/data/drive_api.dart';

/// Fannana: how Drive items read in the list.
class DriveFormat {
  DriveFormat._();

  static String size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    const units = ['KB', 'MB', 'GB', 'TB'];
    var value = bytes / 1024;
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    final digits = value >= 100 || value == value.roundToDouble() ? 0 : 1;
    return '${value.toStringAsFixed(digits)} ${units[unit]}';
  }

  static String date(DateTime date, String locale) {
    final local = date.toLocal();
    final now = DateTime.now();
    final sameDay = local.year == now.year && local.month == now.month && local.day == now.day;
    try {
      if (sameDay) return DateFormat.jm(locale).format(local);
      if (local.year == now.year) return DateFormat.MMMd(locale).format(local);
      return DateFormat.yMMMd(locale).format(local);
    } catch (_) {
      return DateFormat.yMMMd().format(local);
    }
  }

  /// A name safe to save under: no path separators or control characters.
  static String safeFileName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[\\/\x00-\x1F:*?"<>|]'), '_').trim();
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') return 'file';
    return cleaned;
  }

  static IconData icon(DriveItem item) {
    if (item.isFolder) return Icons.folder;
    final type = item.contentType.toLowerCase();
    if (type.startsWith('image/')) return Icons.image_outlined;
    if (type.startsWith('video/')) return Icons.movie_outlined;
    if (type.startsWith('audio/')) return Icons.audiotrack_outlined;
    if (type == 'application/pdf') return Icons.picture_as_pdf_outlined;
    if (type.contains('spreadsheet') || type.contains('excel') || type == 'text/csv') return Icons.table_chart_outlined;
    if (type.contains('presentation') || type.contains('powerpoint')) return Icons.slideshow_outlined;
    if (type.contains('word') || type.startsWith('text/')) return Icons.description_outlined;
    if (type.contains('zip') || type.contains('compressed')) return Icons.folder_zip_outlined;
    return Icons.insert_drive_file_outlined;
  }
}
