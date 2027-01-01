import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../view_models/profile_view_model.dart';

/// The rating after each match, with dashed lines where ranks start and the
/// last session shaded. Touching a point shows the opponent and the change.
class RatingChart extends StatelessWidget {
  const RatingChart({super.key, required this.profile});

  final ProfileView profile;

  /// Whether the first third of the chart runs above [rating], so the line's
  /// label goes below it, out of the way.
  bool _startsAbove(double rating) {
    final early = profile.points.take((profile.points.length / 3).ceil() + 1);
    return early.fold(0.0, (sum, point) => sum + point.rating - rating) > 0;
  }

  @override
  Widget build(BuildContext context) {
    final points = profile.points;
    final last = points.last.match.toDouble();
    final labelStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      backgroundColor: context.colors.card.withValues(alpha: 0.85),
    );
    return SizedBox(
      height: 180,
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
                color: context.colors.divider,
              ),
            ],
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              for (final line in profile.rankLines)
                HorizontalLine(
                  y: line.rating,
                  color: context.colors.textSecondary.withValues(alpha: 0.5),
                  strokeWidth: 1,
                  dashArray: const [4, 4],
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: _startsAbove(line.rating)
                        ? Alignment.bottomLeft
                        : Alignment.topLeft,
                    style: labelStyle,
                    labelResolver: (_) => line.label,
                  ),
                ),
            ],
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => context.colors.text,
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  LineTooltipItem(
                    points[spot.x.toInt()].label,
                    TextStyle(
                      color: context.colors.card,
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
              color: context.colors.green,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: FlDotData(
                checkToShowDot: (spot, _) => spot.x == last,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 5,
                  color: context.colors.green,
                  strokeWidth: 2.5,
                  strokeColor: context.colors.card,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: context.colors.green.withValues(alpha: 0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
