
enum Lang {
  en('English', 'EN'),
  si('සිංහල', 'සිං'),
  ta('தமிழ்', 'த');

  const Lang(this.native, this.short);
  final String native;
  final String short;
  static Lang parse(String? s) => Lang.values.firstWhere((l) => l.name == s, orElse: () => Lang.en);
}

/// Trilingual text. Sinhala and Tamil are drafts; falls back to English per key.
class L10n {
  const L10n(this.en, [this.si, this.ta]);
  final String en;
  final String? si;
  final String? ta;

  factory L10n.fromJson(Object? j) {
    if (j is String) return L10n(j);
    final m = (j as Map?)?.cast<String, dynamic>() ?? const {};
    return L10n((m['en'] ?? '') as String, m['si'] as String?, m['ta'] as String?);
  }

  String of(Lang l) => switch (l) {
        Lang.en => en,
        Lang.si => (si == null || si!.isEmpty) ? en : si!,
        Lang.ta => (ta == null || ta!.isEmpty) ? en : ta!,
      };
  @override
  String toString() => en;
}

L10n l10nOf(Object? j) => L10n.fromJson(j);
