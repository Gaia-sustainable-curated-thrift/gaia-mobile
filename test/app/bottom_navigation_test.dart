import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/core/design_system/gaia_design.dart';
import 'package:gaia_mobile/main.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_home_page.dart';

void main() {
  testWidgets('bottom navigation leaves space for the page content', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const SizedBox.expand(key: Key('page-content')),
          bottomNavigationBar: GaiaBottomNavigation(selected: 0, onTap: (_) {}),
        ),
      ),
    );
    final pageSize = tester.getSize(find.byKey(const Key('page-content')));
    expect(pageSize.height, greaterThan(400));
    expect(
      tester.getSize(find.byType(GaiaBottomNavigation)).height,
      lessThan(120),
    );
  });

  testWidgets(
    'app allows content behind floating navigation with scroll clearance',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      await tester.pumpWidget(const MyApp());
      await tester.pump();
      expect(find.byType(ProductHomePage), findsOneWidget);
      expect(
        tester.getSize(find.byType(ProductHomePage)).height,
        greaterThan(400),
      );
      expect(find.byType(GaiaBottomNavigation), findsOneWidget);
      expect(
        tester.getRect(find.byType(ProductHomePage)).bottom,
        greaterThan(tester.getRect(find.byType(GaiaBottomNavigation)).top),
      );
      expect(find.byType(GaiaBottomScrollSpace), findsOneWidget);
    },
  );
}
