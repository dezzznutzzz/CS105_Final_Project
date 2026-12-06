import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/repositories/assessment_repository.dart';
import '../../core/services/prediction/onnx_prediction_service.dart';
import '../../core/services/prediction/prediction_service.dart';
import '../../models/user_profile.dart';
import '../assessment/assessment_screen.dart';
import '../assessment/assessment_result_screen.dart';
import '../batch/batch_prediction_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, required this.user});

  final User user;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final Set<int> _visitedTabs = {0};
  final PredictionService _predictionService = OnnxPredictionService.instance;
  final AssessmentRepository _assessmentRepository =
      AssessmentRepository.instance;

  UserProfile get _profile => UserProfile.fromFirebaseUser(widget.user);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncForCurrentUser();
  }

  @override
  void didUpdateWidget(covariant MainScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid == widget.user.uid) return;
    _selectedIndex = 0;
    _visitedTabs
      ..clear()
      ..add(0);
    _syncForCurrentUser();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncForCurrentUser();
  }

  void _syncForCurrentUser() {
    unawaited(
      _assessmentRepository
          .syncPending(widget.user.uid)
          .then<void>((_) {}, onError: (Object _) {}),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _selectedIndex = index;
      _visitedTabs.add(index);
    });
  }

  Widget _buildTab(int index, Widget child) => TickerMode(
    enabled: _selectedIndex == index,
    child: _visitedTabs.contains(index) ? child : const SizedBox.shrink(),
  );

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildTab(
        0,
        DashboardScreen(
          profile: _profile,
          userId: widget.user.uid,
          onStartAssessment: () => _selectTab(1),
          onOpenBatchPrediction: _openBatchPrediction,
          onOpenHistory: () => _selectTab(2),
          onOpenProfile: () => _selectTab(3),
          onOpenAssessment: _openAssessment,
        ),
      ),
      _buildTab(
        1,
        AssessmentScreen(
          predictionService: _predictionService,
          assessmentRepository: _assessmentRepository,
          userId: widget.user.uid,
          isActive: _selectedIndex == 1,
          onNavigateHome: () => _selectTab(0),
        ),
      ),
      _buildTab(
        2,
        HistoryScreen(
          key: ValueKey('history-${widget.user.uid}'),
          userId: widget.user.uid,
          onStartAssessment: () => _selectTab(1),
          onOpenRecord: _openAssessment,
        ),
      ),
      _buildTab(3, ProfileScreen(profile: _profile)),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: screens),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Theme.of(context).dividerColor),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(
                    context,
                  ).colorScheme.shadow.withValues(alpha: .12),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: _selectTab,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.assignment_outlined),
                    selectedIcon: Icon(Icons.assignment_rounded),
                    label: 'Assess',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.history_outlined),
                    selectedIcon: Icon(Icons.history_rounded),
                    label: 'History',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAssessment(String assessmentId) async {
    final userId = widget.user.uid;
    try {
      final record = await _assessmentRepository.getRecord(
        userId,
        assessmentId,
      );
      if (!mounted || record == null || widget.user.uid != userId) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => AssessmentResultScreen(
            result: record.prediction,
            record: record,
            isHistorical: true,
            backActionLabel: 'Back to history',
            onBackHome: () => Navigator.of(context).pop(),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This assessment could not be opened.')),
      );
    }
  }

  void _openBatchPrediction() {
    final userId = widget.user.uid;
    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        settings: const RouteSettings(name: '/batch-prediction'),
        pageBuilder: (context, animation, secondaryAnimation) =>
            BatchPredictionScreen(
              userId: userId,
              onStartAnother: _openBatchPrediction,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(.04, 0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: child,
              ),
            ),
        transitionDuration: const Duration(milliseconds: 320),
      ),
    );
  }
}
