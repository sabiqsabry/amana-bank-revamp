/// Small models owned by the Me feature (sign-in history, temporary limit increases).
library;

import 'rules.dart';

enum SignInMethod { fingerprint, passwordCode, password }

class SignInEvent {
  const SignInEvent(this.id, this.at, this.device, this.place, this.method, this.ok);
  final String id, at, device, place;
  final SignInMethod method;
  final bool ok;
}

/// Demo sign-in history (fictional); one blocked attempt shows what a failure looks like.
const demoSignInHistory = <SignInEvent>[
  SignInEvent('h1', '2026-12-24T09:28:00+05:30', 'Pixel 8 (this phone)', 'Colombo, Sri Lanka', SignInMethod.fingerprint, true),
  SignInEvent('h2', '2026-12-23T21:05:00+05:30', 'Pixel 8 (this phone)', 'Colombo, Sri Lanka', SignInMethod.passwordCode, true),
  SignInEvent('h3', '2026-12-10T20:42:00+05:30', 'Chrome on macOS', 'Colombo, Sri Lanka', SignInMethod.passwordCode, true),
  SignInEvent('h4', '2026-12-02T03:17:00+05:30', 'Unknown browser', 'Outside Sri Lanka (demo)', SignInMethod.password, false),
  SignInEvent('h5', '2026-11-28T08:40:00+05:30', 'Pixel 8 (this phone)', 'Colombo, Sri Lanka', SignInMethod.fingerprint, true),
];

/// A raised daily limit that lapses at the end of the demo day.
class TempIncrease {
  const TempIncrease({required this.key, required this.previousMinor, required this.raisedToMinor, required this.until});
  final LimitKey key;
  final int previousMinor, raisedToMinor;
  /// ISO date-time the increase lapses.
  final String until;
}
