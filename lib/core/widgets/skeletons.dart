import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'shimmer_card.dart';

/// A single grey placeholder block. Base colour is [AppColors.surface2] so the
/// shimmer sweep (see [ShimmerCard]) reads clearly on top of it.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Placeholder that mirrors a `MetricCard` while data loads.
class _MetricCardSkeleton extends StatelessWidget {
  const _MetricCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 64, height: 12),
          SizedBox(height: 14),
          SkeletonBox(width: 96, height: 22),
          SizedBox(height: 10),
          SkeletonBox(width: 80, height: 11),
        ],
      ),
    );
  }
}

/// Full-screen loading placeholder for the dashboard.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerCard(
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          const SkeletonBox(width: 72, height: 20),
          const SizedBox(height: 16),
          for (var row = 0; row < 2; row++) ...[
            const Row(
              children: [
                Expanded(child: _MetricCardSkeleton()),
                SizedBox(width: 12),
                Expanded(child: _MetricCardSkeleton()),
              ],
            ),
            const SizedBox(height: 12),
          ],
          const SkeletonBox(height: 52, radius: 16),
          const SizedBox(height: 24),
          const SkeletonBox(width: 120, height: 20),
          const SizedBox(height: 16),
          const SkeletonBox(height: 120, radius: 12),
        ],
      ),
    );
  }
}

/// A single card-row placeholder that matches the list tiles used across
/// products / credit / expenses / sales.
class _ListTileSkeleton extends StatelessWidget {
  const _ListTileSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const SkeletonBox(width: 44, height: 44, radius: 12),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 140, height: 15),
                SizedBox(height: 8),
                SkeletonBox(width: 80, height: 12),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const SkeletonBox(width: 56, height: 15),
        ],
      ),
    );
  }
}

/// Loading placeholder for a scrollable list.
class ListSkeleton extends StatelessWidget {
  final int count;
  final EdgeInsetsGeometry padding;

  const ListSkeleton({
    super.key,
    this.count = 6,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerCard(
      child: ListView(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < count; i++) const _ListTileSkeleton(),
        ],
      ),
    );
  }
}
