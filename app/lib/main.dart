import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations, Material, MaterialApp, MaterialType, ThemeData;
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:path_provider/path_provider.dart';

import 'data/db.dart';
import 'data/words.dart';
import 'logic/store.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'services/device.dart';
import 'services/store_shop.dart';
import 'services/supabase_cloud.dart';
import 'ui/parts.dart';
import 'ui/quality.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final (dir, book, cloud, shop) = await (getApplicationSupportDirectory(), WordBook.load(), SupabaseCloud.start(), StoreShop.start()).wait;
  final store = Store(db: Db.open('${dir.path}/progress.db'), book: book, cloud: cloud, shop: shop, reminders: DeviceReminders(), speech: DeviceSpeech(), files: DeviceFiles());
  runApp(App(store: store));
  SlowPhoneWatch(store).start();
}

class App extends StatelessWidget {
  const App({super.key, required this.store, this.fontFamily});
  final Store store;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) => Scope(
        store: store,
        child: MaterialApp(
          title: 'Dil Sınavı Hazırlık',
          debugShowCheckedModeBanner: false,
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          theme: ThemeData(brightness: Brightness.light, fontFamily: fontFamily, colorSchemeSeed: Ice.button),
          darkTheme: ThemeData(brightness: Brightness.dark, fontFamily: fontFamily, colorSchemeSeed: Ice.button),
          builder: (context, child) => AnnotatedRegion(
            value: SystemUiOverlayStyle(
              statusBarBrightness: Ice.of(context).dark ? Brightness.dark : Brightness.light,
              statusBarIconBrightness: Ice.of(context).dark ? Brightness.light : Brightness.dark,
              systemNavigationBarIconBrightness: Ice.of(context).dark ? Brightness.light : Brightness.dark,
              statusBarColor: const Color(0x00000000),
              systemNavigationBarColor: const Color(0x00000000),
              systemNavigationBarContrastEnforced: false,
            ),
            child: Material(type: MaterialType.transparency, child: child),
          ),
          home: Builder(builder: (c) => Scope.of(c).onboarded ? const Shell() : const Onboarding()),
        ),
      );
}
