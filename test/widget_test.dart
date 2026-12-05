import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/app.dart';
import 'package:final_project/core/constants/app_constants.dart';

void main() {
  testWidgets('StressLens opens on the branded login screen', (tester) async {
    await tester.pumpWidget(StressLensApp(authStateStream: Stream.value(null)));
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.title, AppConstants.appName);
    expect(materialApp.theme?.useMaterial3, isTrue);
    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.tagline), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.byIcon(Icons.self_improvement_rounded), findsOneWidget);
  });
}
