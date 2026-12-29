import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:greenrain/main.dart';
import 'package:greenrain/providers/theme_provider.dart';
import 'package:greenrain/providers/wallet_provider.dart';

void main() {
  testWidgets('App shows onboarding on first launch', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => WalletProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: const PaySwiftApp(seenOnboarding: false),
      ),
    );

    expect(find.text('Skip'), findsOneWidget);
  });
}
