import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_redux/flutter_redux.dart';

import 'app/app.dart';
import 'features/auth/redux/auth_actions.dart';
import 'features/notifications/services/firebase_messaging_service.dart';
import 'redux/app_state.dart';
import 'redux/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      await Firebase.initializeApp();
      await FirebaseMessagingService.instance.initialize();
    } on FirebaseException catch (error) {
      debugPrint('Firebase initialization failed; push disabled: $error');
    } on PlatformException catch (error) {
      debugPrint('Firebase initialization failed; push disabled: $error');
    }
  }

  final store = createStore();
  store.dispatch(RestoreSessionAction());

  runApp(StoreProvider<AppState>(store: store, child: const App()));
}
