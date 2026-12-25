import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/app_state.dart';
import 'data/mock_banking_repository.dart';
import 'debug/demo_states.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  final demo = kDebugMode && demoState.isNotEmpty;
  if (demo) await prefs.setBool('onboarded', true);
  final repo = MockBankingRepository();
  await repo.load();
  final state = AppState(repo, prefs, skipSplash: demo);
  if (demo) await applyDemoState(state, repo);
  runApp(AmanaApp(state: state));
}
