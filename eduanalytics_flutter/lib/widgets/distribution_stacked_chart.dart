import 'package:flutter/material.dart';

import '../models/alert_config.dart';
import '../theme/app_theme.dart';
import '../utils/alert_calculator.dart';

/// Biểu đồ thanh ngang xếp chồng 3 màu (Cao / Trung bình / Thấp) theo khoảng điểm hoặc chuyên cần.
class DistributionStackedChart extends StatelessWidget {
  const DistributionStackedChart({
    super.key,
    required this.mode,
    required this.bands,
    required this.selectedBand,
    required this.onModeChanged,
    required this.onBandToggled,
  });

  final DistributionMode mode;
  final List<DistributionBand> bands;
  final int? selectedBand;
  final ValueChanged<DistributionMode> onModeChanged;
  final ValueChanged<int> onBandToggled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;
    final mute = isDark ? EduColors.darkMute : EduColors.lightMute;
    final bg = isDark ? EduColors.darkBg : EduColors.lightBg;
    final line = isDark ? EduColors.darkLine : EduColors.lightLine;
    final ink = isDark ? EduColors.darkInk : EduColors.lightInk;
    final card = isDark ? EduColors.darkCard : EduColors.lightCard;
    final barOutline = isDark ? EduColors.darkBar : EduColors.lightBar;

    var maxTotal = 1;
    for (final b in bands) {
      if (b.total > maxTotal) maxTotal = b.total;
    }

    return EduCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 4,
              spacing: 12,
              children: [
                const Text(
                  'Sinh viên phân bố thế nào?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Thanh dài hơn nghĩa là nhiều sinh viên hơn. Bấm vào một thanh để lọc danh sách bên dưới.',
                  style: TextStyle(fontSize: 13, color: mute),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DistributionMode.values.map((m) {
                final active = m == mode;
                return InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => onModeChanged(m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: active ? ink : bg,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: active ? ink : line),
                    ),
                    child: Text(
                      m.label,
                      style: TextStyle(
                        fontSize: 14,
                        color: active ? card : ink,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            ...bands.map((band) {
              final isSelected = selectedBand == band.index;
              final segments = [
                ('CAO', 'Cao', band.cao),
                ('TB', 'Trung bình', band.tb),
                ('THAP', 'Thấp', band.thap),
              ];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onBandToggled(band.index),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? bg : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: isSelected
                          ? Border.all(color: barOutline, width: 1.8)
                          : null,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 112,
                          child: Text(
                            band.label,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final maxW = constraints.maxWidth;
                              return SizedBox(
                                height: 24,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: segments
                                          .where((seg) => seg.$3 > 0)
                                          .map((seg) {
                                        final width =
                                            (seg.$3 / maxTotal) * maxW;
                                        return Tooltip(
                                          message:
                                              '${seg.$2}: ${seg.$3} sinh viên',
                                          child: Container(
                                            width: width,
                                            height: 24,
                                            color: EduColors.riskColor(
                                              seg.$1,
                                              brightness,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 34,
                          child: Text(
                            '${band.total}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            Text(
              selectedBand == null
                  ? 'Màu thanh theo mức cảnh báo: đỏ là Cao, vàng là Trung bình, xanh là Thấp.'
                  : 'Đang lọc nhóm “${bands[selectedBand!].label}”. Bấm lại vào thanh để bỏ lọc.',
              style: TextStyle(fontSize: 13, color: mute),
            ),
          ],
        ),
      ),
    );
  }
}
