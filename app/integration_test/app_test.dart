import 'package:dilsinavihazirlik/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/flow.dart';

/// The real app with its real database on a real operating system.
/// Run with: flutter test integration_test -d DEVICE
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first start, a round, every tab and a set of questions', (t) async {
    await app.main();
    await useTheApp(t);
  });
}
