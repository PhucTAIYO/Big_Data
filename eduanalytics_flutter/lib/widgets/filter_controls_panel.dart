import 'package:flutter/material.dart';

import '../models/alert_config.dart';
import '../models/student_record.dart';
import '../theme/app_theme.dart';

/// Thanh tìm kiếm, lọc mức cảnh báo/trạng thái tư vấn, sắp xếp, chỉnh ngưỡng và xuất CSV.
class FilterControlsPanel extends StatelessWidget {
  const FilterControlsPanel({
    super.key,
    required this.searchController,
    required this.highGpaController,
    required this.mediumGpaController,
    required this.mediumAttController,
    required this.levelFilter,
    required this.contactFilter,
    required this.sortBy,
    required this.filteredCount,
    required this.onSearchChanged,
    required this.onLevelFilterChanged,
    required this.onContactFilterChanged,
    required this.onSortByChanged,
    required this.onThresholdsChanged,
    required this.onResetThresholds,
    required this.onExportCsv,
  });

  final TextEditingController searchController;
  final TextEditingController highGpaController;
  final TextEditingController mediumGpaController;
  final TextEditingController mediumAttController;
  final RiskLevel? levelFilter;
  final ContactStatus? contactFilter;
  final StudentSortBy sortBy;
  final int filteredCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<RiskLevel?> onLevelFilterChanged;
  final ValueChanged<ContactStatus?> onContactFilterChanged;
  final ValueChanged<StudentSortBy> onSortByChanged;
  final VoidCallback onThresholdsChanged;
  final VoidCallback onResetThresholds;
  final VoidCallback onExportCsv;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mute = isDark ? EduColors.darkMute : EduColors.lightMute;
    final bg = isDark ? EduColors.darkBg : EduColors.lightBg;
    final line = isDark ? EduColors.darkLine : EduColors.lightLine;

    InputDecoration fieldDeco({String? hint}) => InputDecoration(
          hintText: hint,
          isDense: true,
          filled: true,
          fillColor: bg,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: line),
          ),
        );

    Widget labeled(String title, double width, Widget child) {
      return SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 13, color: mute)),
            const SizedBox(height: 4),
            child,
          ],
        ),
      );
    }

    return EduCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 14,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            labeled(
              'Tìm mã sinh viên',
              165,
              TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                decoration: fieldDeco(hint: 'ví dụ SV0123'),
              ),
            ),
            labeled(
              'Mức cảnh báo',
              140,
              InputDecorator(
                decoration: fieldDeco(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<RiskLevel?>(
                    value: levelFilter,
                    isDense: true,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<RiskLevel?>(
                        value: null,
                        child: Text('Tất cả'),
                      ),
                      ...RiskLevel.values.map(
                        (lv) => DropdownMenuItem<RiskLevel?>(
                          value: lv,
                          child: Text(lv.label),
                        ),
                      ),
                    ],
                    onChanged: onLevelFilterChanged,
                  ),
                ),
              ),
            ),
            labeled(
              'Trạng thái liên hệ',
              165,
              InputDecorator(
                decoration: fieldDeco(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<ContactStatus?>(
                    value: contactFilter,
                    isDense: true,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<ContactStatus?>(
                        value: null,
                        child: Text('Tất cả'),
                      ),
                      ...ContactStatus.values.map(
                        (c) => DropdownMenuItem<ContactStatus?>(
                          value: c,
                          child: Text(c.label),
                        ),
                      ),
                    ],
                    onChanged: onContactFilterChanged,
                  ),
                ),
              ),
            ),
            labeled(
              'Sắp xếp',
              210,
              InputDecorator(
                decoration: fieldDeco(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<StudentSortBy>(
                    value: sortBy,
                    isDense: true,
                    isExpanded: true,
                    items: StudentSortBy.values
                        .map(
                          (s) => DropdownMenuItem<StudentSortBy>(
                            value: s,
                            child: Text(s.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) onSortByChanged(v);
                    },
                  ),
                ),
              ),
            ),
            labeled(
              'Mức Cao: điểm dưới',
              130,
              TextField(
                controller: highGpaController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => onThresholdsChanged(),
                decoration: fieldDeco(),
              ),
            ),
            labeled(
              'Mức TB: điểm dưới',
              130,
              TextField(
                controller: mediumGpaController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => onThresholdsChanged(),
                decoration: fieldDeco(),
              ),
            ),
            labeled(
              'Chuyên cần dưới (%)',
              138,
              TextField(
                controller: mediumAttController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => onThresholdsChanged(),
                decoration: fieldDeco(),
              ),
            ),
            TextButton.icon(
              onPressed: onResetThresholds,
              icon: const Icon(Icons.restart_alt, size: 18),
              label: const Text('Mặc định'),
            ),
            OutlinedButton.icon(
              onPressed: filteredCount > 0 ? onExportCsv : null,
              icon: const Icon(Icons.copy_all_outlined, size: 18),
              label: Text('Copy CSV ($filteredCount)'),
            ),
          ],
        ),
      ),
    );
  }
}
