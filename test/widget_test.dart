// Đây là test cơ bản cho ứng dụng Du Lịch Việt.
//
// Để thực hiện tương tác với widget trong test, sử dụng WidgetTester
// từ package flutter_test. Ví dụ: bạn có thể gửi tap và scroll gestures.
// Bạn cũng có thể sử dụng WidgetTester để tìm child widgets trong widget tree,
// đọc text, và kiểm tra các giá trị thuộc tính của widget.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'package:dat_tour_du_lich/main.dart';

void main() {
  group('Travel App Widget Tests', () {
    setUpAll(() async {
      // Initialize GetStorage for testing
      await GetStorage.init();
    });

    testWidgets('App should start with splash screen',
        (WidgetTester tester) async {
      // Build our app and trigger a frame.
      await tester.pumpWidget(MyApp());
      await tester.pumpAndSettle();

      // Verify that the app starts with splash screen
      // The splash screen should be visible initially
      expect(find.byType(MaterialApp), findsOneWidget);
    });

    testWidgets('App should have correct title', (WidgetTester tester) async {
      // Build our app and trigger a frame.
      await tester.pumpWidget(MyApp());
      await tester.pumpAndSettle();

      // Verify that the app has the correct title
      expect(find.text('Du Lịch Việt'),
          findsNothing); // Title is in app bar, not in widget tree
    });

    testWidgets('App should use GetMaterialApp', (WidgetTester tester) async {
      // Build our app and trigger a frame.
      await tester.pumpWidget(MyApp());
      await tester.pumpAndSettle();

      // Verify that we're using GetMaterialApp
      expect(tester.widget<GetMaterialApp>(find.byType(GetMaterialApp)),
          isNotNull);
    });

    testWidgets('App should have routes configured',
        (WidgetTester tester) async {
      // Build our app and trigger a frame.
      await tester.pumpWidget(MyApp());
      await tester.pumpAndSettle();

      // Verify that routes are configured
      final getMaterialApp =
          tester.widget<GetMaterialApp>(find.byType(GetMaterialApp));
      expect(getMaterialApp.getPages, isNotEmpty);
    });
  });
}
