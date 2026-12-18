import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Thanh tổng hợp tỷ lệ 3 mức cảnh báo (Cao / Trung bình / Thấp) + chú thích.
class SplitSummaryBar extends StatelessWidget {
  const SplitSummaryBar({
    super.key,
    required this.caoCount,
    required this.tbCount,
    required this.thapCount,
  });

  final int caoCount;
  final int tbCount;
  final int thapCount;

  @override
  Widget build(BuildContext context) {
    final total = caoCount + tbCount + thapCount;
    final safeTotal = total == 0 ? 1 : total;
    final brightness = Theme.of(context).brightness;
    final muteColor = brightness == Brightness.dark
        ? EduColors.darkMute
        : EduColors.lightMute;

    final items = [
      ('CAO', 'Cao', caoCount),
      ('TB', 'Trung bình', tbCount),
      ('THAP', 'Thấp', thapCount),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 40,
            child: Row(
              children: items.map((item) {
                final code = item.$1;
                final count = item.$3;
                final flex = count > 0 ? count * 1000 : 1;
                final pct = count / safeTotal * 100;
                return Expanded(
                  flex: flex,
                  child: Container(
                    color: EduColors.riskColor(code, brightness),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: pct > 9
                        ? Text(
                            '$count',
                            style: TextStyle(
                              color: EduColors.riskForeground(code),
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                          )
                        : const SizedBox.shrink(),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 18,
          runSpacing: 6,
          children: items.map((item) {
            final code = item.$1;
            final label = item.$2;
            final count = item.$3;
            final pct = (count / safeTotal * 100).toStringAsFixed(1);
            return RichText(
              text: TextSpan(
                style: DefaultTextStyle.of(context).style.copyWith(
                      fontSize: 14,
                      color: muteColor,
                    ),
                children: [
                  TextSpan(
                    text: '$label ',
                    style: TextStyle(
                      color: EduColors.riskColor(code, brightness),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: '$count sinh viên ($pct%)'),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
