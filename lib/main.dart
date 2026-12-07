import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFF38BDF8);

void main() => runApp(const SahmApp());

class SahmApp extends StatelessWidget {
  const SahmApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class Goal {
  Goal(this.name, this.target, this.saved, this.monthly);
  String name;
  double target;
  double saved;
  double monthly;
  Map<String, dynamic> toJson() => {'n': name, 't': target, 's': saved, 'm': monthly};
  static Goal from(Map<String, dynamic> j) => Goal(j['n'] as String, (j['t'] as num).toDouble(),
      (j['s'] as num).toDouble(), (j['m'] as num).toDouble());
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<Goal> goals = [];
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('sahm.goals');
    setState(() {
      ar = p.getBool('sahm.ar') ?? false;
      goals = raw == null
          ? <Goal>[]
          : (jsonDecode(raw) as List).map((e) => Goal.from(e as Map<String, dynamic>)).toList();
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('sahm.goals', jsonEncode(goals.map((g) => g.toJson()).toList()));
  }

  String money(double v) {
    final r = v.round();
    final str = r.toString();
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
      buf.write(str[i]);
    }
    return buf.toString();
  }

  Future<void> _addGoal() async {
    final n = TextEditingController();
    final t = TextEditingController();
    final m = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF11141F),
          title: Text(s.t('New goal', 'هدف جديد')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: n, decoration: InputDecoration(labelText: s.t('What for', 'الهدف'))),
            const SizedBox(height: 10),
            TextField(
                controller: t,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: s.t('Target amount', 'المبلغ المطلوب'))),
            const SizedBox(height: 10),
            TextField(
                controller: m,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: s.t('Saving per month', 'التوفير الشهري'))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('Cancel', 'إلغاء'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('Add', 'إضافة'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final target = double.tryParse(t.text.trim());
    if (n.text.trim().isEmpty || target == null || target <= 0) return;
    setState(() => goals.add(Goal(n.text.trim(), target, 0, double.tryParse(m.text.trim()) ?? 0)));
    _save();
  }

  Future<void> _deposit(Goal g) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF11141F),
          title: Text(s.t('Add to ${g.name}', 'ضيف على ${g.name}')),
          content: TextField(
              controller: c,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('Amount', 'المبلغ'))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('Cancel', 'إلغاء'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('Add', 'إضافة'))),
          ],
        ),
      ),
    );
    final v = double.tryParse(c.text.trim());
    if (ok != true || v == null) return;
    setState(() => g.saved += v);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final totalTarget = goals.fold<double>(0, (p, g) => p + g.target);
    final totalSaved = goals.fold<double>(0, (p, g) => p + g.saved);
    return Screen(
      title: 'SAHM',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('sahm.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('Save for it, month by month.', 'وفّر لها، شهر بشهر.'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('Give each goal a target and a monthly amount. The app says how many months are left.',
                  'حدد لكل هدف مبلغ وكم بتوفر في الشهر. التطبيق يقول فاضل كام شهر.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Panel(
            accent: _accent,
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Label(s.t('Saved so far', 'المتوفّر لحد الآن'), accent: _accent),
                  const SizedBox(height: 8),
                  Big(text: money(totalSaved), size: 28),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(s.t('of ${money(totalTarget)}', 'من ${money(totalTarget)}'),
                    style: const TextStyle(color: Color(0xFF9AA3B8))),
                const SizedBox(height: 8),
                Text('${goals.length} ${s.t('goals', 'أهداف')}',
                    style: const TextStyle(color: Color(0xFF6E778C), fontSize: 12)),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          Solid(label: s.t('New goal', 'هدف جديد'), accent: _accent, icon: Icons.add, onTap: _addGoal),
          const SizedBox(height: 20),
          if (goals.isEmpty)
            Panel(
                child: Text(s.t('No goals yet. Add one above.', 'مفيش أهداف لسه. ضيف هدف فوق.'),
                    style: const TextStyle(color: Color(0xFF9AA3B8)))),
          ...goals.map((g) {
            final p = g.target == 0 ? 0.0 : g.saved / g.target;
            final left = g.target - g.saved;
            final months = g.monthly <= 0 ? -1 : (left / g.monthly).ceil();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                        child: Text(g.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF6E778C)),
                      onPressed: () {
                        setState(() => goals.remove(g));
                        _save();
                      },
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text('${money(g.saved)} / ${money(g.target)}',
                      style: const TextStyle(color: Color(0xFF9AA3B8), fontSize: 13)),
                  const SizedBox(height: 10),
                  Bar(value: p, accent: _accent),
                  const SizedBox(height: 10),
                  Row(children: [
                    Text('${(p * 100).clamp(0, 999).toStringAsFixed(0)}%',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        months < 0
                            ? s.t('Set a monthly amount to see the timeline.', 'حدد مبلغ شهري تشوف المدة.')
                            : (left <= 0
                                ? s.t('Goal reached.', 'الهدف اتحقق.')
                                : s.t('$months months left at ${money(g.monthly)} a month',
                                    'فاضل $months شهر بتوفير ${money(g.monthly)} شهريًا')),
                        style: const TextStyle(color: Color(0xFF8C96AE), fontSize: 12),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Solid(
                      label: s.t('Add money', 'ضيف مبلغ'),
                      accent: const Color(0xFF1E293B),
                      icon: Icons.savings_outlined,
                      onTap: () => _deposit(g)),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }
}
