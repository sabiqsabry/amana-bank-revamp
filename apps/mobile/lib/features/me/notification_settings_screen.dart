// NOTIFICATION SETTINGS: prayer-aware quiet window (opt-in, city picker, never location) and per-category channels.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/group.dart';
import '../../design/components/controls.dart';
import '../../design/components/feedback.dart';
import '../../design/components/list_row.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/l10n.dart';
import '../../domain/models.dart';
import '../../domain/quiet_window.dart';
import '../../l10n/strings_me.dart';
import 'me_widgets.dart';

L10n prayerName(String p) => switch (p) {
      'fajr' => MeStr.fajr,
      'dhuhr' => MeStr.dhuhr,
      'asr' => MeStr.asr,
      'maghrib' => MeStr.maghrib,
      _ => MeStr.isha,
    };

/// Per-category delivery channels, stored on this device only.
abstract final class ChannelPrefs {
  static const kinds = ['payment', 'reminder', 'security', 'financing', 'profit'];
  static const channels = ['push', 'sms', 'email'];
  static bool _default(String kind, String ch) => switch (ch) {
        'push' => true,
        'sms' => kind == 'security' || kind == 'payment' || kind == 'financing',
        _ => kind == 'profit',
      };
  static bool get(SharedPreferences p, String kind, String ch) => kind == 'security' && ch != 'email' ? true : (p.getBool('ch.$kind.$ch') ?? _default(kind, ch));
  static Future<void> set(SharedPreferences p, String kind, String ch, bool v) => p.setBool('ch.$kind.$ch', v);
}

L10n kindName(String k) => switch (k) {
      'payment' => MeStr.kindPayment,
      'reminder' => MeStr.kindReminder,
      'security' => MeStr.kindSecurity,
      'financing' => MeStr.kindFinancing,
      _ => MeStr.kindProfit,
    };

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  Future<void> _save(QuietWindow w) async {
    try {
      await context.repo.setQuietWindow(w);
    } on RepositoryException catch (e) {
      if (mounted) AmanaToast.show(context, e.message, kind: BannerKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final w = repo.preferences.quietWindow;
    final t = context.t;
    final city = cityById(w.city);
    final spans = quietSpans(city.times, w.minutesAround, w.prayers);
    return PageScaffold(
      title: context.tr(MeStr.notifSettings),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: grouped([
        SectionHeader(context.tr(MeStr.quietTitle), padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.xs)),
        Text(context.tr(MeStr.quietLead), style: t.labelMuted),
        const SizedBox(height: Sp.sm),
        ToggleRow(title: context.tr(MeStr.quietSwitch), value: w.enabled, onChanged: (v) => _save(w.copyWith(enabled: v)), divider: false),
        if (w.enabled) ...[
          ListRow(
            title: context.tr(MeStr.quietCity), subtitle: '${w.city} · ${context.tr(MeStr.demoTimes)}', minHeight: 64,
            trailing: Icon(LucideIcons.chevronsUpDown, size: 18, color: context.c.muted), onTap: () => _pickCity(w), semanticLabel: '${context.tr(MeStr.quietCity)}: ${w.city}',
          ),
          Padding(padding: const EdgeInsets.only(bottom: Sp.md), child: Text(context.tr(MeStr.quietCityHint), style: t.disclosure)),
          Padding(padding: const EdgeInsets.only(bottom: Sp.sm), child: Text(context.tr(MeStr.quietAround), style: t.label)),
          Segmented<int>(
            value: [10, 15, 30].contains(w.minutesAround) ? w.minutesAround : 15,
            onChanged: (v) => _save(w.copyWith(minutesAround: v)),
            items: [for (final m in [10, 15, 30]) SegmentItem(m, '±$m ${context.tr(MeStr.minutesShort)}', semanticLabel: '$m ${context.tr(MeStr.minutesShort)}')],
          ),
          Padding(padding: const EdgeInsets.only(top: Sp.lg, bottom: Sp.sm), child: Text(context.tr(MeStr.quietPrayers), style: t.label)),
          Wrap(spacing: Sp.sm, runSpacing: Sp.sm, children: [
            for (final p in prayerOrder)
              ToggleChip(
                label: context.tr(prayerName(p)), selected: w.prayers.contains(p),
                onTap: () {
                  final next = [for (final q in prayerOrder) if (q == p ? !w.prayers.contains(p) : w.prayers.contains(q)) q];
                  _save(w.copyWith(prayers: next));
                },
              ),
          ]),
          SectionHeader(context.tr(MeStr.quietToday), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xs)),
          _DayStrip(spans: spans),
          const SizedBox(height: Sp.sm),
          for (final s in spans)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Semantics(
                label: '${context.tr(prayerName(s.prayer))} ${s.at}, ${MeFormat.hm(s.startMin)} – ${MeFormat.hm(s.endMin)}', excludeSemantics: true,
                child: Row(children: [
                  Expanded(child: Text('${context.tr(prayerName(s.prayer))}  ${s.at}', style: t.label)),
                  Text('${MeFormat.hm(s.startMin)} – ${MeFormat.hm(s.endMin)}', style: t.figure.copyWith(fontSize: 14)),
                ]),
              ),
            ),
          Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Text(context.tr(MeStr.demoTimes), style: t.disclosure)),
        ],
        SectionHeader(context.tr(MeStr.exampleTitle), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.sm)),
        QuietExample(window: w),
        SectionHeader(context.tr(MeStr.channelsTitle), padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xs)),
        Text(context.tr(MeStr.channelsLead), style: t.labelMuted),
        const SizedBox(height: Sp.sm),
        for (final k in ChannelPrefs.kinds) _ChannelRow(kind: k),
        const SizedBox(height: Sp.xl),
      ])),
    );
  }

  Future<void> _pickCity(QuietWindow w) async {
    final picked = await showAmanaSheet<String>(
      context,
      semanticLabel: context.tr(MeStr.quietCity),
      builder: (ctx) => SheetScaffold(
        title: ctx.tr(MeStr.quietCity),
        child: Column(children: [
          for (final c in demoCities)
            ListRow(
              title: c.id, subtitle: 'Dhuhr ${c.times['dhuhr']}', minHeight: 56, onTap: () => Navigator.of(ctx).pop(c.id), chevron: false,
              trailing: c.id == w.city ? Icon(LucideIcons.check, size: 20, color: ctx.c.primary) : null,
              semanticLabel: '${c.id}${c.id == w.city ? ', ${ctx.tr(MeStr.brSelected)}' : ''}',
            ),
          Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(ctx.tr(MeStr.quietCityHint), style: ctx.t.disclosure)),
        ]),
      ),
    );
    if (picked != null && picked != w.city) await _save(w.copyWith(city: picked));
  }
}

/// A 24-hour strip with the quiet spans filled. Drawn, not an image; labelled for screen readers by the list below it.
class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.spans});
  final List<QuietSpan> spans;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return ExcludeSemantics(
      child: Column(children: [
        SizedBox(height: 28, width: double.infinity, child: CustomPaint(painter: _StripPainter(spans: spans, fill: c.primary, track: c.surfaceAlt, line: c.outline))),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final h in const ['00', '06', '12', '18', '24']) Text(h, style: t.caption)]),
      ]),
    );
  }
}

class _StripPainter extends CustomPainter {
  _StripPainter({required this.spans, required this.fill, required this.track, required this.line});
  final List<QuietSpan> spans;
  final Color fill, track, line;
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    canvas.drawRRect(r, Paint()..color = track);
    canvas.save();
    canvas.clipRRect(r);
    for (final s in spans) {
      final a = s.startMin / 1440 * size.width, b = s.endMin / 1440 * size.width;
      canvas.drawRect(Rect.fromLTRB(a, 0, (b - a) < 3 ? a + 3 : b, size.height), Paint()..color = fill);
    }
    canvas.restore();
    final tick = Paint()..color = line..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final x = size.width * i / 4;
      canvas.drawLine(Offset(x, size.height - 6), Offset(x, size.height), tick);
    }
    canvas.drawRRect(r, Paint()..color = line..style = PaintingStyle.stroke..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.spans != spans || old.fill != fill;
}

/// The worked example: a profit notice and a fraud alert both arrive four minutes into a Dhuhr quiet window.
/// Uses the user's real settings, so switching the window off or changing the city changes the result.
class QuietExample extends StatelessWidget {
  const QuietExample({super.key, required this.window});
  final QuietWindow window;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final city = cityById(window.city);
    final spans = quietSpans(city.times, window.minutesAround, window.prayers);
    // Example time: four minutes before Dhuhr, or noon if Dhuhr is not chosen.
    final dhuhr = toMinutes(city.times['dhuhr']!);
    final minute = dhuhr - 4;
    final profit = decideQuiet(kind: 'profit', alwaysDeliver: false, minute: minute, enabled: window.enabled, spans: spans);
    final fraud = decideQuiet(kind: 'security', alwaysDeliver: true, minute: minute, enabled: window.enabled, spans: spans);
    final at = MeFormat.hm(minute);
    Widget line({required IconData icon, required String title, required QuietDecision d, required Key key}) {
      final result = d.held ? '${context.tr(MeStr.exampleHeld)} ${MeFormat.hm(d.releaseAtMin!)}' : context.tr(MeStr.exampleNow);
      final tone = d.held ? MeTone.brand : MeTone.good;
      return Padding(
        key: key,
        padding: const EdgeInsets.symmetric(vertical: Sp.sm),
        child: Semantics(
          container: true, label: '$title. $result', excludeSemantics: true,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 36, height: 36, decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle), child: Icon(icon, size: 17, color: c.onPrimarySoft)),
            const SizedBox(width: Sp.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t.bodyStrong),
                const SizedBox(height: 4),
                MeTag(result, icon: d.held ? LucideIcons.moon : LucideIcons.shieldCheck, tone: tone),
              ]),
            ),
          ]),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(Sp.lg, Sp.md, Sp.lg, Sp.md),
      decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rMd, border: Border.all(color: c.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${context.tr(MeStr.exampleIntro)} $at (${context.tr(prayerName('dhuhr'))} ${city.times['dhuhr']}, ${window.city})', style: t.label),
        line(icon: LucideIcons.sprout, title: context.tr(MeStr.exampleProfit), d: profit, key: const ValueKey('example-profit')),
        line(icon: LucideIcons.shieldAlert, title: context.tr(MeStr.exampleFraud), d: fraud, key: const ValueKey('example-fraud')),
        if (!window.enabled) Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Text(context.tr(MeStr.exampleOff), style: t.disclosure)),
        Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Text(context.tr(MeStr.demoTimes), style: t.disclosure)),
      ]),
    );
  }
}

class _ChannelRow extends StatefulWidget {
  const _ChannelRow({required this.kind});
  final String kind;
  @override
  State<_ChannelRow> createState() => _ChannelRowState();
}

class _ChannelRowState extends State<_ChannelRow> {
  @override
  Widget build(BuildContext context) {
    final prefs = context.app.prefs;
    final kind = widget.kind;
    final on = [for (final ch in ChannelPrefs.channels) if (ChannelPrefs.get(prefs, kind, ch)) context.tr(_chName(ch))];
    return ListRow(
      title: context.tr(kindName(kind)), subtitle: on.isEmpty ? context.tr(MeStr.off) : on.join(' · '), minHeight: 64,
      onTap: () => showAmanaSheet<void>(context, semanticLabel: context.tr(kindName(kind)), builder: (_) => _ChannelSheet(kind: kind, prefs: prefs)).then((_) { if (mounted) setState(() {}); }),
    );
  }
}

L10n _chName(String ch) => switch (ch) { 'push' => MeStr.chPush, 'sms' => MeStr.chSms, _ => MeStr.chEmail };

class _ChannelSheet extends StatefulWidget {
  const _ChannelSheet({required this.kind, required this.prefs});
  final String kind;
  final SharedPreferences prefs;
  @override
  State<_ChannelSheet> createState() => _ChannelSheetState();
}

class _ChannelSheetState extends State<_ChannelSheet> {
  @override
  Widget build(BuildContext context) {
    final locked = widget.kind == 'security';
    return SheetScaffold(
      title: context.tr(kindName(widget.kind)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, ch) in ChannelPrefs.channels.indexed)
          ToggleRow(
            title: context.tr(_chName(ch)), value: ChannelPrefs.get(widget.prefs, widget.kind, ch), divider: i < 2,
            onChanged: locked && ch != 'email' ? null : (v) async { await ChannelPrefs.set(widget.prefs, widget.kind, ch, v); if (mounted) setState(() {}); },
          ),
        if (locked) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(context.tr(MeStr.chSecurityLocked), style: context.t.disclosure)),
      ]),
    );
  }
}
