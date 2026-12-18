// ============================================================================
// CUSTOM WIDGET DÁN VÀO FLUTTERFLOW (Custom Code -> Widgets -> StackedDistributionChart)
// Tên Widget: StackedDistributionChart
// Parameters:
//   - width (double?)
//   - height (double?)
//   - studentsJson (List<dynamic>?)
//   - mode (String, default 'gpa')
//   - selectedBand (int, default -1)
//   - highGpa (double, default 4.5)
//   - medGpa (double, default 5.5)
//   - medAtt (double, default 70.0)
//   - onBandTap (Future Function(int bandIndex)?)
// ============================================================================

import 'package:flutter/material.dart';

class StackedDistributionChart extends StatefulWidget {
  const StackedDistributionChart({
    super.key,
    this.width,
    this.height,
    this.studentsJson,
    this.mode = 'gpa',
    this.selectedBand = -1,
    this.highGpa = 4.5,
    this.medGpa = 5.5,
    this.medAtt = 70.0,
    this.onBandTap,
  });

  final double? width;
  final double? height;
  final List<dynamic>? studentsJson;
  final String mode;
  final int selectedBand;
  final double highGpa;
  final double medGpa;
  final double medAtt;
  final Future Function(int bandIndex)? onBandTap;

  @override
  State<StackedDistributionChart> createState() =>
      _StackedDistributionChartState();
}

class _StackedDistributionChartState extends State<StackedDistributionChart> {
  String _riskLevel(double gpa, double att, int nFail) {
    if (gpa < widget.highGpa || nFail >= 3 || (att < 60 && nFail >= 1)) {
      return 'CAO';
    }
    if (gpa < widget.medGpa || att < widget.medAtt || nFail >= 2) {
      return 'TB';
    }
    return 'THAP';
  }

  @override
  Widget build(BuildContext context) {
    final isAtt = widget.mode == 'att';
    final labels = isAtt
        ? const ['Dưới 60%', '60% đến 70%', '70% đến 80%', 'Từ 80% trở lên']
        : const [
            'Dưới 4 điểm',
            'Từ 4 đến 5',
            'Từ 5 đến 6',
            'Từ 6 đến 7',
            'Từ 7 trở lên',
          ];
    final cutoffs = isAtt ? const [60.0, 70.0, 80.0] : const [4.0, 5.0, 6.0, 7.0];

    final cao = List<int>.filled(labels.length, 0);
    final tb = List<int>.filled(labels.length, 0);
    final thap = List<int>.filled(labels.length, 0);

    for (final item in widget.studentsJson ?? const []) {
      final m = item as Map<String, dynamic>;
      final gpa = (m['gpa'] as num?)?.toDouble() ?? 0.0;
      final att = (m['att'] as num?)?.toDouble() ?? 0.0;
      final nFail = (m['n_fail'] as num?)?.toInt() ?? 0;

      final value = isAtt ? att : gpa;
      var idx = 0;
      while (idx < cutoffs.length && value >= cutoffs[idx]) {
        idx++;
      }

      final lv = _riskLevel(gpa, att, nFail);
      if (lv == 'CAO') {
        cao[idx]++;
      } else if (lv == 'TB') {
        tb[idx]++;
      } else {
        thap[idx]++;
      }
    }

    var maxTotal = 1;
    for (var i = 0; i < labels.length; i++) {
      final t = cao[i] + tb[i] + thap[i];
      if (t > maxTotal) maxTotal = t;
    }

    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(labels.length, (i) {
          final total = cao[i] + tb[i] + thap[i];
          final selected = widget.selectedBand == i;
          return InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () async {
              if (widget.onBandTap != null) {
                await widget.onBandTap!(selected ? -1 : i);
              }
            },
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? Theme.of(context).colorScheme.surfaceContainerHighest
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: selected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 1.6,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(labels[i], style: const TextStyle(fontSize: 13.5)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final maxW = constraints.maxWidth;
                        final segments = [
                          ('Cao', cao[i], const Color(0xFFC0392B)),
                          ('Trung bình', tb[i], const Color(0xFFD99A06)),
                          ('Thấp', thap[i], const Color(0xFF2F7D5B)),
                        ];
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: segments
                                  .where((s) => s.$2 > 0)
                                  .map(
                                    (s) => Tooltip(
                                      message: '${s.$1}: ${s.$2} sinh viên',
                                      child: Container(
                                        width: (s.$2 / maxTotal) * maxW,
                                        height: 22,
                                        color: s.$3,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '$total',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
