import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/assessment_summary.dart';
import '../../models/user_profile.dart';
import '../../widgets/dashboard/assessment_banner.dart';
import '../../widgets/dashboard/overview_card.dart';
import '../../widgets/dashboard/recent_assessments.dart';
import '../../widgets/dashboard/wellness_reminder.dart';
import '../../widgets/entrance_animation.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.profile,
    required this.onStartAssessment,
    required this.onOpenHistory,
    required this.onOpenProfile,
  });

  final UserProfile profile;
  final VoidCallback onStartAssessment;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenProfile;

  String get _firstName {
    final name = profile.fullName.trim();
    if (name.isEmpty) return 'student';
    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const summary = AssessmentSummary();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(
                              color: AppColors.mistBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.self_improvement_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('StressLens', style: theme.textTheme.titleLarge),
                          const Spacer(),
                          IconButton.filledTonal(
                            tooltip: 'Profile',
                            onPressed: onOpenProfile,
                            icon: Text(_initials(profile.fullName)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Hello, $_firstName',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Take a moment for yourself. Your well-being matters.',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 24),
                      EntranceAnimation(
                        delay: const Duration(milliseconds: 80),
                        child: AssessmentBanner(onStart: onStartAssessment),
                      ),
                      const SizedBox(height: 28),
                      Text('Your overview', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 10),
                      EntranceAnimation(
                        delay: const Duration(milliseconds: 150),
                        child: Row(
                          children: [
                            Expanded(
                              child: OverviewCard(
                                title: 'Total assessments',
                                value: '${summary.totalCount}',
                                icon: Icons.assignment_outlined,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OverviewCard(
                                title: 'Latest stress level',
                                value: summary.latestStressLevel ?? '—',
                                icon: Icons.insights_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Recent assessments',
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          TextButton(
                            onPressed: onOpenHistory,
                            child: const Text('See all'),
                          ),
                        ],
                      ),
                      EntranceAnimation(
                        delay: const Duration(milliseconds: 220),
                        child: RecentAssessments(onViewHistory: onOpenHistory),
                      ),
                      const SizedBox(height: 20),
                      const EntranceAnimation(
                        delay: Duration(milliseconds: 280),
                        child: WellnessReminder(),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2);
    final initials = parts.map((part) => part[0].toUpperCase()).join();
    return initials.isEmpty ? 'S' : initials;
  }
}
