import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:efg_learning/main.dart';

void main() {
  testWidgets('App démarre sans erreur', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: EfgLearningApp()));
    expect(find.byType(MaterialApp), findsNothing); // MaterialApp.router
    expect(find.byType(ProviderScope), findsOneWidget);
  });
}
