import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../view_models/profile_view_model.dart';

/// The rating after each match, with dashed lines where ranks start and the
/// last session shaded. Touching a point shows the opponent and the change.
class RatingChart extends StatelessWidget {
  const RatingChart({super.key, required this.profile});

  final ProfileView profile;

  @override
  Widget build(BuildContext context) {
    final points = profile.points;
    final last = points.last.match.toDouble();
    final labelStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontSize: 10, fontWeight: FontWeight.w600);
    return SizedBox(
      height: 150,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: last,
          minY: profile.minY,
          maxY: profile.maxY,
          titlesData: const FlTitlesData(show: false),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          rangeAnnotations: RangeAnnotations(
            verticalRangeAnnotations: [
              VerticalRangeAnnotation(
                x1: profile.lastSessionFrom,
                x2: last,
                color: AppColors.divider,
              ),
            ],
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              for (final line in profile.rankLines)
                HorizontalLine(
                  y: line.rating,
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                  strokeWidth: 1,
                  dashArray: const [4, 4],
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: Alignment.topLeft,
                    style: labelStyle,
                    labelResolver: (_) => line.label,
                  ),
                ),
            ],
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.text,
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  LineTooltipItem(
                    points[spot.x.toInt()].label,
                    const TextStyle(
                      color: AppColors.card,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (final point in points)
                  FlSpot(point.match.toDouble(), point.rating),
              ],
              color: AppColors.green,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: FlDotData(
                checkToShowDot: (spot, _) => spot.x == last,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 5,
                  color: AppColors.green,
                  strokeWidth: 2.5,
                  strokeColor: AppColors.card,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.green.withValues(alpha: 0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
