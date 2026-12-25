/// Plays the customer workflows for the demonstration film while
/// videos/scripts/capture/record_ios.py records the simulator. Test code only.
///
/// Protocol (stdout), times in ms from time zero, positions from 0 to 1:
/// `REC:start <clip>`, `REC:ev <type> <ms> <x> <y> <x2> <y2> <label>`,
/// `REC:stop <clip> <seconds>`. A magenta frame marks time zero.
/// `--dart-define=CLIPS=a,b` records only those clips.
library;

import 'package:amana_refresh/app/app.dart';
import 'package:amana_refresh/app/app_state.dart';
import 'package:amana_refresh/data/mock_banking_repository.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _only = String.fromEnvironment('CLIPS');

class Shot {
  Shot(this.t, this.name);
  final WidgetTester t;
  final String name;
  late AppState state;
  final _cover = ValueNotifier(false);
  final _clock = Stopwatch();
  int _pointer = 100;

  Widget _rig(Widget? app) => Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          fit: StackFit.expand,
          children: [
            app ?? const SizedBox(),
            ValueListenableBuilder(
              valueListenable: _cover,
              builder: (_, on, _) => on ? const ColoredBox(color: Color(0xFFFF00FF)) : const SizedBox(),
            ),
          ],
        ),
      );

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));
  Size get _size => t.view.physicalSize / t.view.devicePixelRatio;

  void log(String type, String label, [Offset? a, Offset? b]) {
    String f(double v, double of) => (v / of).toStringAsFixed(4);
    final p = a ?? Offset.zero, q = b ?? Offset.zero;
    // ignore: avoid_print
    print('REC:ev $type ${_clock.elapsedMilliseconds} ${f(p.dx, _size.width)} ${f(p.dy, _size.height)} '
        '${f(q.dx, _size.width)} ${f(q.dy, _size.height)} $label');
  }

  void screen(String label) => log('screen', label);

  /// Logs a result moment and holds on it.
  Future<void> result(String label, [int hold = 2800]) async {
    log('result', label);
    await wait(hold);
  }

  /// Starts recording on the first frame of the app (launch) or on a settled Home.
  Future<void> begin({bool dark = false, bool launch = false}) async {
    SharedPreferences.setMockInitialValues({'onboarded': true, 'theme': dark ? 'dark' : 'light'});
    final prefs = await SharedPreferences.getInstance();
    final repo = MockBankingRepository(latency: const Duration(milliseconds: 250));
    await repo.load();
    state = AppState(repo, prefs, skipSplash: !launch);
    if (launch) {
      await t.pumpWidget(_rig(null));
    } else {
      await repo.signInWithBiometrics();
      await t.pumpWidget(_rig(AmanaApp(state: state)));
      await wait(2500);
    }
    // ignore: avoid_print
    print('REC:start $name');
    await wait(2000);
    _cover.value = true;
    await wait(700);
    _cover.value = false;
    if (launch) await t.pumpWidget(_rig(AmanaApp(state: state)));
    await t.pump();
    _clock.start();
  }

  /// `.last` finders throw instead of being empty while nothing matches.
  bool _found(Finder f) {
    try {
      return f.evaluate().isNotEmpty;
    } on StateError {
      return false;
    }
  }

  Future<void> waitFor(Finder f) async {
    for (var i = 0; i < 80 && !_found(f); i++) {
      await wait(100);
    }
    if (!_found(f)) throw StateError('not found: ${f.describeMatch(Plurality.one)}');
  }

  /// Scrolls so that [f] is comfortably on screen, if it is not already.
  Future<void> reveal(Finder f, {double at = .55, bool always = false}) async {
    await waitFor(f);
    final y = t.getCenter(f).dy;
    if (!always && y > 90 && y < _size.height - 150) return;
    log('scroll', 'scroll');
    await Scrollable.ensureVisible(t.element(f), alignment: at, duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic);
    await wait(500);
  }

  /// A real touch: no test crosshair is painted, unlike WidgetTester.tap.
  Future<void> tap(Finder f, String label, {int after = 1100, bool scroll = true}) async {
    await waitFor(f);
    if (scroll) await reveal(f);
    final p = t.getCenter(f);
    log('tap', label, p);
    final id = ++_pointer;
    GestureBinding.instance.handlePointerEvent(PointerDownEvent(viewId: t.view.viewId, pointer: id, position: p));
    await wait(120);
    GestureBinding.instance.handlePointerEvent(PointerUpEvent(viewId: t.view.viewId, pointer: id, position: p));
    await wait(after);
  }

  Future<void> drag(Offset from, Offset to, String label, {int ms = 800, int after = 900}) async {
    log('drag', label, from, to);
    final id = ++_pointer, view = t.view.viewId;
    GestureBinding.instance.handlePointerEvent(PointerDownEvent(viewId: view, pointer: id, position: from));
    var last = from;
    final steps = ms ~/ 16;
    for (var i = 1; i <= steps; i++) {
      await wait(16);
      final p = Offset.lerp(from, to, Curves.easeInOut.transform(i / steps))!;
      GestureBinding.instance.handlePointerEvent(PointerMoveEvent(viewId: view, pointer: id, position: p, delta: p - last));
      last = p;
    }
    await wait(120);
    GestureBinding.instance.handlePointerEvent(PointerUpEvent(viewId: view, pointer: id, position: to));
    await wait(after);
  }

  /// Smooth scroll of the first scrollable inside [within].
  Future<void> scroll(Finder within, double to, {int ms = 1200, int after = 1200}) async {
    final s = t.state<ScrollableState>(find.descendant(of: within, matching: find.byType(Scrollable)).first);
    log('scroll', 'scroll');
    await s.position.animateTo(to.clamp(0, s.position.maxScrollExtent), duration: Duration(milliseconds: ms), curve: Curves.easeInOutCubic);
    await wait(after);
  }

  Future<void> type(Finder field, String word, String label, {int after = 1200}) async {
    log('type', label, t.getCenter(field));
    t.testTextInput.register();
    for (var i = 1; i <= word.length; i++) {
      await wait(190);
      t.testTextInput.enterText(word.substring(0, i));
    }
    await wait(after);
    t.testTextInput.unregister();
  }

  /// Keys on the app's own amount pad.
  Future<void> keys(String digits) async {
    for (final d in digits.split('')) {
      await tap(k('pad-$d'), 'key $d', after: 260, scroll: false);
    }
  }

  Future<void> back({int after = 1200}) async {
    await tap(find.bySemanticsLabel('Back').last, 'Back', after: after, scroll: false);
  }

  /// Review screen to result.
  Future<void> authorise() async {
    await tap(txt('Continue to authorise'), 'Continue to authorise', after: 1500);
    screen('Authorise');
    await tap(k('biometric'), 'Fingerprint or face', after: 400);
    await waitFor(txt('Done'));
  }

  Future<void> end() async {
    final seconds = (_clock.elapsedMilliseconds / 1000 * 60).round() / 60;
    // ignore: avoid_print
    print('REC:stop $name ${seconds.toStringAsFixed(3)}');
    await wait(2500);
  }
}

Finder k(String key) => find.byKey(ValueKey(key));
Finder txt(String s) => find.text(s).last;
Finder has(String s) => find.textContaining(s).last;
Finder sem(String s) => find.bySemanticsLabel(RegExp(s)).last;

void shot(String name, Future<void> Function(Shot s) script) {
  if (_only.isNotEmpty && !_only.split(',').contains(name)) return;
  testWidgets(name, (t) async {
    final binding = t.binding as LiveTestWidgetsFlutterBinding;
    binding.shouldPropagateDevicePointerEvents = true;
    final semantics = t.ensureSemantics();
    try {
      final s = Shot(t, name);
      await script(s);
      await s.end();
      await t.pumpWidget(const SizedBox());
    } finally {
      semantics.dispose();
      binding.shouldPropagateDevicePointerEvents = false;
    }
  });
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  shot('M01-signin', (s) async {
    await s.begin(launch: true);
    await s.waitFor(txt('Use fingerprint or face'));
    s.screen('Sign in');
    await s.wait(1800);
    await s.tap(txt('Use fingerprint or face'), 'Use fingerprint or face', after: 600);
    await s.waitFor(txt('Pay a bill'));
    s.screen('Home');
    await s.wait(3200);
    await s.tap(sem('^Hide balances'), 'Hide balances', after: 1800);
    await s.tap(sem('^Show balances'), 'Show balances', after: 1600);
    await s.scroll(find.byType(AmanaApp), 380, ms: 1600, after: 2600);
  });

  shot('M02-contract', (s) async {
    await s.begin();
    s.screen('Home');
    await s.wait(900);
    await s.tap(has('Amãna Savings'), 'Amãna Savings', after: 2200);
    s.screen('Account');
    await s.tap(sem('^Mudaraba\\.'), 'Mudaraba', after: 500);
    await s.result('What Mudaraba means', 4200);
  });

  shot('M03-bill', (s) async {
    await s.begin();
    s.screen('Home');
    await s.wait(1200);
    await s.tap(txt('Pay a bill'), 'Pay a bill', after: 1800);
    s.screen('Saved bills');
    await s.wait(700);
    await s.tap(has('CEB'), 'Electricity bill', after: 2200);
    s.screen('Bill');
    await s.wait(900);
    await s.tap(txt('Review'), 'Review', after: 2000);
    s.screen('Review');
    await s.wait(1200);
    await s.authorise();
    await s.result('Paid', 3600);
    await s.tap(txt('Done'), 'Done', after: 900);
  });

  shot('M04-qr', (s) async {
    await s.begin();
    s.screen('Home');
    await s.wait(900);
    await s.tap(txt('Scan'), 'Scan', after: 1800);
    s.screen('Scan to pay');
    await s.tap(k('demo-qr-1'), 'Use demo QR with a fixed amount', after: 1800);
    await s.result('Merchant name check', 2400);
    await s.tap(has('Yes, pay'), 'Yes, pay', after: 2200);
    s.screen('Amount');
    await s.wait(900);
    await s.tap(txt('Review'), 'Review', after: 2000);
    s.screen('Review');
    await s.wait(900);
    await s.authorise();
    await s.result('Paid', 3000);
  });

  shot('M05-notenough', (s) async {
    await s.begin();
    await s.wait(700);
    await s.tap(txt('Send'), 'Send', after: 1800);
    s.screen('Send money');
    await s.tap(has('Fathima Nazeer'), 'Payee Umma', after: 1800);
    s.screen('Amount');
    await s.keys('900000');
    await s.result('Not enough money', 3600);
  });

  shot('M06-card', (s) async {
    await s.begin();
    await s.wait(700);
    await s.tap(txt('Me'), 'Me', after: 1500);
    s.screen('Me');
    await s.tap(txt('Cards'), 'Cards', after: 2000);
    s.screen('Cards');
    await s.wait(1000);
    await s.tap(txt('Freeze card'), 'Freeze card', after: 1500);
    s.screen('Confirm freeze');
    await s.tap(find.textContaining(RegExp(r'^Freeze( card)?$')).last, 'Freeze', after: 800);
    await s.result('Card frozen', 2600);
    await s.tap(txt('Unfreeze card'), 'Unfreeze card', after: 1300);
    await s.tap(find.textContaining(RegExp(r'^Unfreeze( card)?$')).last, 'Unfreeze', after: 800);
    await s.result('Card active', 1800);
  });

  shot('M07-pot', (s) async {
    await s.begin();
    await s.wait(700);
    await s.tap(txt('Plan'), 'Plan', after: 1600);
    s.screen('Plan');
    await s.wait(1200);
    await s.tap(txt('Pots'), 'Pots', after: 1800);
    s.screen('Pots');
    await s.wait(900);
    await s.tap(has('Hajj 2031'), 'Hajj 2031', after: 2200);
    s.screen('Pot');
    await s.wait(1600);
    await s.tap(txt('Move money in'), 'Move money in', after: 1600);
    s.screen('Move money');
    await s.wait(500);
    await s.type(find.byType(TextField).last, '7500', '7500', after: 1200);
    await s.tap(txt('Review'), 'Review', after: 2000);
    s.screen('Review move');
    await s.wait(1000);
    await s.tap(has('aside'), 'Put aside', after: 1500);
    await s.tap(txt('Authorise'), 'Authorise', after: 600);
    await s.waitFor(txt('Done'));
    await s.result('Set aside', 3000);
  });

  shot('M08-home-ownership', (s) async {
    await s.begin();
    await s.wait(700);
    await s.tap(txt('Plan'), 'Plan', after: 1500);
    await s.tap(txt('Your financing'), 'Your financing', after: 1800);
    s.screen('Financing');
    await s.wait(900);
    await s.tap(has('Home Finance'), 'Home Finance', after: 2200);
    s.screen('Diminishing Musharaka');
    await s.wait(2600);
    await s.scroll(find.byType(AmanaApp), 420, ms: 1700, after: 2400);
    await s.scroll(find.byType(AmanaApp), 860, ms: 1700, after: 900);
    await s.tap(txt('1,000,000'), 'Extra payment of 1,000,000', after: 700);
    await s.result('What an extra payment changes', 3200);
  });

  shot('M09-give', (s) async {
    await s.begin();
    await s.wait(700);
    await s.tap(txt('Plan'), 'Plan', after: 1500);
    await s.tap(txt('Give'), 'Give', after: 2200);
    s.screen('Give');
    await s.wait(2400);
    await s.scroll(find.byType(AmanaApp), 420, ms: 1600, after: 2600);
  });

  shot('M10-dark', (s) async {
    await s.begin();
    await s.wait(900);
    await s.tap(txt('Me'), 'Me', after: 1400);
    await s.tap(txt('Settings'), 'Settings', after: 2000);
    s.screen('Settings');
    await s.wait(900);
    await s.tap(txt('Dark'), 'Dark', after: 400);
    await s.result('Dark theme', 2400);
    await s.back();
    await s.tap(txt('Home'), 'Home', after: 600);
    await s.result('Home in dark', 3000);
  });

  shot('M11-security', (s) async {
    await s.begin(dark: true);
    await s.wait(900);
    await s.tap(sem('^Notifications'), 'Notifications', after: 2200);
    s.screen('Notifications');
    await s.wait(1400);
    await s.tap(has('sign-in'), 'New sign-in alert', after: 2200);
    s.screen('Devices');
    await s.result('Devices', 3200);
  });

  shot('M12-languages', (s) async {
    await s.begin(dark: true);
    await s.wait(900);
    await s.tap(txt('Me'), 'Me', after: 1400);
    await s.tap(txt('Settings'), 'Settings', after: 1800);
    await s.tap(txt('සිංහල'), 'Sinhala', after: 400);
    await s.result('Sinhala', 2200);
    await s.tap(txt('தமிழ்'), 'Tamil', after: 400);
    await s.result('Tamil', 2200);
  });
}
