import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/repositories/assessment_repository.dart';
import '../../models/assessment_record.dart';
import '../../models/assessment_statistics.dart';
import '../../models/user_profile.dart';
import '../../widgets/dashboard/assessment_banner.dart';
import '../../widgets/dashboard/batch_prediction_card.dart';
import '../../widgets/dashboard/overview_card.dart';
import '../../widgets/dashboard/recent_assessments.dart';
import '../../widgets/dashboard/wellness_reminder.dart';
import '../../widgets/entrance_animation.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.profile,
    required this.onStartAssessment,
    required this.onOpenBatchPrediction,
    required this.onOpenHistory,
    required this.onOpenProfile,
    required this.userId,
    required this.onOpenAssessment,
  });

  final UserProfile profile;
  final VoidCallback onStartAssessment;
  final VoidCallback onOpenBatchPrediction;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenProfile;
  final String userId;
  final ValueChanged<String> onOpenAssessment;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repository = AssessmentRepository.instance;
  List<AssessmentRecord> _records = const [];
  StreamSubscription<String>? _subscription;
  bool _loaded = false;
  bool _loadFailed = false;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _listenForChanges();
    _loadRecords();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId == widget.userId) return;
    _loadGeneration++;
    _records = const [];
    _loaded = false;
    _subscription?.cancel();
    _listenForChanges();
    _loadRecords();
  }

  void _listenForChanges() {
    _subscription = _repository
        .watchChanges(widget.userId)
        .listen((_) => _loadRecords());
  }

  Future<void> _loadRecords() async {
    final generation = ++_loadGeneration;
    try {
      final records = await _repository.getHistory(widget.userId);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _records = records;
        _loaded = true;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _records = const [];
        _loaded = true;
        _loadFailed = true;
      });
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    _subscription?.cancel();
    super.dispose();
  }

  UserProfile get profile => widget.profile;

  String get _firstName {
    final name = profile.fullName.trim();
    if (name.isEmpty) return 'student';
    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = AssessmentStatistics.fromRecords(_records);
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
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.secondaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.self_improvement_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('StressLens', style: theme.textTheme.titleLarge),
                          const Spacer(),
                          IconButton.filledTonal(
                            tooltip: 'Profile',
                            onPressed: widget.onOpenProfile,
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
                        child: AssessmentBanner(
                          onStart: widget.onStartAssessment,
                        ),
                      ),
                      const SizedBox(height: 12),
                      EntranceAnimation(
                        delay: const Duration(milliseconds: 120),
                        child: BatchPredictionCard(
                          onTap: widget.onOpenBatchPrediction,
                        ),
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
                                value: !_loaded
                                    ? '…'
                                    : _loadFailed
                                    ? '—'
                                    : '${summary.totalCount}',
                                icon: Icons.assignment_outlined,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OverviewCard(
                                title: 'Latest stress level',
                                value: !_loaded || _loadFailed
                                    ? '—'
                                    : summary
                                              .latest
                                              ?.prediction
                                              .stressLevel
                                              .label ??
                                          '—',
                                icon: Icons.insights_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (summary.latest != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Latest check-in · ${_formatDate(summary.latest!.completedAtUtc.toLocal())}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      if (_loadFailed) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _loadRecords,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text(
                            'Could not load local history. Retry',
                          ),
                        ),
                      ],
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
                            onPressed: widget.onOpenHistory,
                            child: const Text('See all'),
                          ),
                        ],
                      ),
                      EntranceAnimation(
                        delay: const Duration(milliseconds: 220),
                        child: RecentAssessments(
                          records: _records.take(3).toList(growable: false),
                          onViewHistory: widget.onOpenHistory,
                          onOpenAssessment: widget.onOpenAssessment,
                        ),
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

  static String _formatDate(DateTime date) =>
      '${date.month}/${date.day}/${date.year}';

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
