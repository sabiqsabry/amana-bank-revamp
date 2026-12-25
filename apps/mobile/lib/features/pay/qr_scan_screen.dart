// Scan to pay (simulated LANKAQR). No camera plugin: a viewfinder panel, a "Use demo QR" control and a paste-payload
// field. The payload is parsed locally (EMV-style, check digits verified), then the merchant is confirmed, then the
// same amount, review, authorise and result pipeline runs. The viewfinder is static: nothing loops on a money screen.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/button.dart';
import '../../design/components/fields.dart';
import '../../design/components/list_row.dart';
import '../../design/components/sheet.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/pay_rules.dart';
import '../../domain/rules.dart';
import 'pay_widgets.dart';
import '../../l10n/tr.dart';

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});
  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final _paste = TextEditingController();
  bool _pasteOpen = false, _busy = false;
  String? _error;

  static final _demos = [
    ('Green Leaf Cafe', LankaQr.build(name: 'Green Leaf Cafe', city: 'Colombo 7', mcc: '5812', qrId: 'LK-QR-0044')),
    ('Perera & Sons Pharmacy · LKR 1,850.00', LankaQr.build(name: 'Perera & Sons Pharmacy', city: 'Colombo 4', mcc: '5912', qrId: 'LK-QR-0012', amountMinor: 185000)),
  ];

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  Future<void> _read(String raw) async {
    setState(() { _busy = true; _error = null; });
    final r = LankaQr.parse(raw);
    QrPayload? payload;
    if (r.ok) {
      final p = r.qr!;
      payload = QrPayload(merchant: Merchant(p.merchantName, p.city, p.mcc, p.qrId), amountMinor: p.amountMinor, raw: raw);
    } else if (!raw.trim().startsWith('000201') && raw.trim().toLowerCase().startsWith('demo:')) {
      // The repository's own simulated decoder handles "demo:<merchant>".
      try {
        payload = await context.repo.decodeQr(raw.trim());
      } on RepositoryException catch (e) {
        if (mounted) setState(() { _busy = false; _error = e.message; });
        return;
      }
    }
    if (!mounted) return;
    if (payload == null) {
      Haptics.error();
      setState(() { _busy = false; _error = r.error; });
      announce(context, r.error ?? tl('Could not read the code'));
      return;
    }
    setState(() => _busy = false);
    Haptics.light();
    await _confirm(payload);
  }

  Future<void> _confirm(QrPayload p) async {
    final go = await showAmanaSheet<bool>(context, semanticLabel: tl('Confirm merchant'), builder: (ctx) {
      final t = ctx.t;
      final m = p.merchant;
      return SheetScaffold(
        title: tl('Pay this merchant?'),
        footer: Column(mainAxisSize: MainAxisSize.min, children: [
          AmanaButton(label: p.amountMinor == null ? tl('Yes, enter an amount') : tl('Yes, pay {0}', [Money.format(p.amountMinor!)]), onPressed: () => Navigator.of(ctx).pop(true)),
          const SizedBox(height: Sp.sm),
          AmanaButton(label: tl('No, scan again'), variant: ButtonVariant.quiet, onPressed: () => Navigator.of(ctx).pop(false)),
        ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Monogram(m.name, icon: LucideIcons.store, size: 52),
            const SizedBox(width: Sp.md),
            Expanded(child: Text(m.name, style: t.h3, maxLines: 3, overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: Sp.md),
          FactRow(tl('Where'), m.city.isEmpty ? tl('Not given') : m.city),
          FactRow(tl('Category'), _mcc(m.mcc), detail: tl('Merchant code {0}', [m.mcc])),
          FactRow('QR id', m.qrId ?? 'unknown', mono: true),
          FactRow(tl('Amount'), p.amountMinor == null ? tl('You enter it next') : Money.format(p.amountMinor!), divider: false, strong: p.amountMinor != null),
          Note(tl('The name comes from the code itself. Check it matches the shop in front of you. Simulated LANKAQR: no merchant is connected.')),
        ]),
      );
    });
    if (go == true && mounted) {
      await Routes.toTransfer(context, args: TransferArgs(kind: TransferKind.qr, merchant: p.merchant, amountMinor: p.amountMinor));
    }
  }

  static String _mcc(String mcc) => switch (mcc) {
        '5812' => tl('Restaurants and cafes'),
        '5912' => tl('Pharmacies'),
        '5411' => tl('Grocery and supermarkets'),
        '' => tl('Not given'),
        _ => tl('Retail'),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return PayPage(
      title: tl('Scan to pay'),
      slivers: [
        gutter(
          Padding(
            padding: const EdgeInsets.only(top: Sp.sm),
            child: Semantics(
              label: tl('Camera viewfinder (simulated). No camera is used. Use the demo code or paste a code below.'), container: true,
              child: LayoutBuilder(builder: (context, cons) => ConstrainedBox(
                // Square at normal text, grows with the copy at large text sizes.
                constraints: BoxConstraints(minHeight: cons.maxWidth),
                child: Container(
                  decoration: BoxDecoration(color: c.card, borderRadius: Rad.rLg, border: Border.all(color: c.line)),
                  child: CustomPaint(
                    painter: _ViewfinderPainter(c.onCard),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Sp.xxl),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(LucideIcons.scanLine, size: 36, color: c.onCard.withValues(alpha: 0.8)),
                          const SizedBox(height: Sp.md),
                          Text(tl('Camera is off in this concept'), style: t.bodyStrong.copyWith(color: c.onCard), textAlign: TextAlign.center),
                          const SizedBox(height: Sp.xs),
                          Text(tl('Point it at a LANKAQR code in a real app. Here, use a demo code.'), style: t.label.copyWith(color: c.onCard.withValues(alpha: 0.75)), textAlign: TextAlign.center),
                        ]),
                      ),
                    ),
                  ),
                ),
              )),
            ),
          ),
        ),
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.lg),
          child: Column(children: [
            for (final (i, d) in _demos.indexed)
              Padding(
                padding: EdgeInsets.only(bottom: i == _demos.length - 1 ? 0 : Sp.sm),
                child: AmanaButton(key: ValueKey('demo-qr-$i'), label: i == 0 ? tl('Use demo QR') : tl('Use demo QR with a fixed amount'), icon: LucideIcons.qrCode, variant: i == 0 ? ButtonVariant.primary : ButtonVariant.secondary, loading: _busy, onPressed: () => _read(d.$2)),
              ),
          ]),
        )),
        gutter(Padding(
          padding: const EdgeInsets.only(top: Sp.lg),
          child: _pasteOpen
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AmanaTextField(
                    label: tl('QR text'), hint: '000201…', controller: _paste, maxLines: 3, error: _error, fieldKey: const ValueKey('qr-paste'), textInputAction: TextInputAction.done,
                    helper: tl('Paste the text a QR code holds. We check its digits before reading it.'), onChanged: (_) => setState(() => _error = null),
                  ),
                  const SizedBox(height: Sp.md),
                  AmanaButton(label: tl('Read this code'), onPressed: _paste.text.trim().isEmpty ? null : () => _read(_paste.text), loading: _busy),
                ])
              : AmanaButton(label: tl('Paste a QR payload'), icon: LucideIcons.clipboardPaste, variant: ButtonVariant.quiet, onPressed: () => setState(() => _pasteOpen = true)),
        )),
        gutter(Note(tl('Merchant payments are instant, free, and limited to {0} each (demo).', [Money.format(context.repo.rail('LANKAQR').maxMinor)])), bottom: Sp.xxl),
      ],
    );
  }
}

class _ViewfinderPainter extends CustomPainter {
  _ViewfinderPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 4..strokeCap = StrokeCap.round;
    final m = size.width * 0.12, l = size.width * 0.16;
    final w = size.width, h = size.height;
    for (final (cx, cy, dx, dy) in [(m, m, 1.0, 1.0), (w - m, m, -1.0, 1.0), (m, h - m, 1.0, -1.0), (w - m, h - m, -1.0, -1.0)]) {
      canvas.drawLine(Offset(cx, cy), Offset(cx + dx * l, cy), p);
      canvas.drawLine(Offset(cx, cy), Offset(cx, cy + dy * l), p);
    }
  }

  @override
  bool shouldRepaint(_ViewfinderPainter old) => old.color != color;
}
