import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/trend_state.dart';
import 'interactive_bezier_trend_chart.dart';

class DashboardTrendCard extends StatelessWidget {
  final TrendState trendState;
  final ValueChanged<String> onTimeframeChanged;

  const DashboardTrendCard({
    super.key,
    required this.trendState,
    required this.onTimeframeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final activeTimeframe =
        trendState is TrendLoaded ? (trendState as TrendLoaded).timeframe : 'weekly';

    return Container(
      height: 240,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.grey800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'SPENDING TREND',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.grey500,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _TimeframeToggle(
                activeTimeframe: activeTimeframe,
                onChanged: onTimeframeChanged,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(child: _buildChartContent(context)),
        ],
      ),
    );
  }

  Widget _buildChartContent(BuildContext context) {
    if (trendState is TrendLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (trendState is TrendLoaded) {
      final loaded = trendState as TrendLoaded;
      return InteractiveBezierTrendChart(
        dataPoints: loaded.points.isEmpty
            ? const [0.0, 0.0, 0.0, 0.0, 0.0]
            : loaded.points,
        labels: loaded.labels.isEmpty
            ? const ['-', '-', '-', '-', '-']
            : loaded.labels,
      );
    }
    return Center(
      child: Text(
        'Failed to load trends.',
        style: TextStyle(color: AppColors.grey500),
      ),
    );
  }
}

class _TimeframeToggle extends StatelessWidget {
  final String activeTimeframe;
  final ValueChanged<String> onChanged;

  const _TimeframeToggle({
    required this.activeTimeframe,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey800),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTab(context, 'weekly', 'Weekly'),
          _buildTab(context, 'monthly', 'Monthly'),
        ],
      ),
    );
  }

  Widget _buildTab(BuildContext context, String timeframe, String title) {
    final isSelected = activeTimeframe == timeframe;
    return GestureDetector(
      onTap: () => onChanged(timeframe),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? AppColors.white : AppColors.grey400,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
