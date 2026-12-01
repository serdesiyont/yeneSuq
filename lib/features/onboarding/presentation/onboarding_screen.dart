import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../application/onboarding_providers.dart';

// ── Palette (mirrors web_sample's ShopTrack onboarding) ────────────────
Color get _green => AppColors.c16A34A;
Color get _greenDark => AppColors.c14532D;
Color get _greenMid => AppColors.c15803D;
Color get _greenBright => AppColors.c22C55E;
Color get _green50 => AppColors.cF0FDF4;
Color get _green100 => AppColors.cDCFCE7;
Color get _green200 => AppColors.cBBF7D0;
Color get _greenText => AppColors.c166534;
Color get _mutedBg => AppColors.cF3F4F6;
Color get _border => AppColors.cE5E7EB;
Color get _muted => AppColors.c6B7280;
Color get _ink => AppColors.c111827;
Color get _red => AppColors.cDC2626;
Color get _redBorder => AppColors.cFCA5A5;
Color get _redBg => AppColors.cFEF2F2;
Color get _blue => AppColors.c3B82F6;
Color get _blue50 => AppColors.cEFF6FF;
Color get _blueBorder => AppColors.cBFDBFE;
Color get _amber => AppColors.cD97706;

const _stepLabels = ['WELCOME', 'YOUR STORE', "TODAY'S SALES", "TODAY'S EXPENSES", 'ALMOST DONE'];
const _encouragements = ['', "Nice, let's go!", "You're on fire! 🔥", 'Almost there!', 'Final step! 🏁'];
const _stepProgress = [20, 40, 60, 80, 100];

const _expenseCats = ['Rent', 'Utilities', 'Inventory', 'Staff', 'Supplies', 'Other'];
Map<String, Color> get _catColor => {
  'Rent': AppColors.c15803D,
  'Utilities': AppColors.c16A34A,
  'Inventory': AppColors.c22C55E,
  'Staff': AppColors.c4ADE80,
  'Supplies': AppColors.c86EFAC,
  'Other': AppColors.cBBF7D0,
};
const _catIcon = {
  'Rent': '🏠', 'Utilities': '⚡', 'Inventory': '📦',
  'Staff': '👤', 'Supplies': '🗂️', 'Other': '📌',
};

String _fmt(double n) => '\$${n.toStringAsFixed(2)}';

class _SaleDraft {
  final name = TextEditingController();
  final price = TextEditingController();
  int qty = 1;
  void dispose() { name.dispose(); price.dispose(); }
  double get line => (double.tryParse(price.text) ?? 0) * qty;
  bool get valid => name.text.trim().isNotEmpty && qty > 0 && (double.tryParse(price.text) ?? 0) > 0;
}

class _ExpDraft {
  final amount = TextEditingController();
  final Set<String> cats = {};
  void dispose() => amount.dispose();
  double get value => double.tryParse(amount.text) ?? 0;
  bool get valid => value > 0 && cats.isNotEmpty;
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  bool _done = false;

  final _storeName = TextEditingController();
  final _email = TextEditingController();
  final _sales = <_SaleDraft>[_SaleDraft()];
  final _exps = <_ExpDraft>[_ExpDraft()];
  bool _backup = false;
  bool _agreed = false;

  @override
  void dispose() {
    _storeName.dispose();
    _email.dispose();
    for (final s in _sales) { s.dispose(); }
    for (final e in _exps) { e.dispose(); }
    super.dispose();
  }

  void _next() => setState(() => _step++);

  double get _saleTotal => _sales.fold(0, (s, x) => s + x.line);
  double get _expTotal => _exps.fold(0, (s, x) => s + x.value);
  bool get _hasSales => _sales.any((s) => s.valid);
  bool get _hasExps => _exps.any((e) => e.valid);
  bool get _canFinish => _agreed && (!_backup || _email.text.trim().isNotEmpty);

  Future<void> _finish() async {
    if (!_canFinish) return;
    setState(() => _done = true);
    final data = OnboardData(
      storeName: _storeName.text.trim().isEmpty ? 'My Shop' : _storeName.text.trim(),
      sales: [for (final s in _sales) if (s.valid) OnboardSaleItem(s.name.text.trim(), s.qty, double.parse(s.price.text))],
      expenses: [for (final e in _exps) if (e.valid) OnboardExpenseItem(e.cats.toList(), e.value)],
      email: _email.text,
      backup: _backup,
    );
    // Show the celebration while data is written; flipping the onboarded flag
    // inside completeOnboarding rebuilds the app to the home shell.
    await Future.wait([
      completeOnboarding(ref, data),
      Future.delayed(const Duration(milliseconds: 2200)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Decorative floating orbs
          const _Orb(top: -60, right: -60, size: 180, color: Color(0x1216A34A), period: 7),
          const _Orb(bottom: 140, left: -40, size: 120, color: Color(0x2EFDE68A), period: 9),
          SafeArea(
            child: _done ? const _DoneView() : Column(
              children: [
                _progressHeader(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 380),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, anim) => SlideTransition(
                      position: Tween(begin: const Offset(0.18, 0), end: Offset.zero).animate(anim),
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        child: _buildStep(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressHeader() {
    final pct = _stepProgress[_step];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_stepLabels[_step], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.5, color: _muted)),
                    if (_step > 0) Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(_encouragements[_step], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _green)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: _green50, borderRadius: BorderRadius.circular(999), border: Border.all(color: _green100)),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: pct.toDouble()),
                  duration: const Duration(milliseconds: 550),
                  curve: Curves.easeOut,
                  builder: (_, v, __) => Text('${v.round()}%${_step >= 2 ? ' ⭐' : ''}',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _greenText)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: pct / 100),
              duration: const Duration(milliseconds: 850),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v, minHeight: 12, backgroundColor: _green100,
                valueColor: AlwaysStoppedAnimation(_green),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _step == i ? 20 : 7, height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: i < _step ? _green : i == _step ? _greenBright : _green100,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0: return _welcome();
      case 1: return _storeStep();
      case 2: return _salesStep();
      case 3: return _expensesStep();
      default: return _backupStep();
    }
  }

  // ── Step 0 ──
  Widget _welcome() {
    Widget feature(IconData icon, String label, Color color, Color bg) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withValues(alpha: 0.13))),
        child: Column(children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 8),
        _FloatBob(child: Container(
          width: 128, height: 128,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [_green100, _green200], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: _green.withValues(alpha: 0.28), blurRadius: 40, offset: const Offset(0, 12))],
          ),
          child: Icon(Icons.storefront, size: 60, color: _green),
        )),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(color: AppColors.cFEFCE8, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.cFEF08A)),
          child: Text('✨ Free · No subscription required', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.cA16207)),
        ),
        const SizedBox(height: 16),
        Text.rich(TextSpan(children: [
          TextSpan(text: 'Welcome to '),
          TextSpan(text: 'ShopTrack', style: TextStyle(color: _green)),
        ]), textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.1, color: _ink)),
        const SizedBox(height: 12),
        Text('Your pocket business manager — products, sales, expenses & credits, all in one beautiful app.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5, color: _muted)),
        const SizedBox(height: 28),
        Row(children: [
          feature(Icons.inventory_2_outlined, 'Products', _green, _green50),
          const SizedBox(width: 10),
          feature(Icons.shopping_bag_outlined, 'Sales', AppColors.cB45309, AppColors.cFEF9C3),
          const SizedBox(width: 10),
          feature(Icons.credit_card, 'Credits', AppColors.c1D4ED8, _blue50),
        ]),
        const SizedBox(height: 32),
        _GreenButton(label: 'Get Started', icon: Icons.arrow_forward_rounded, onTap: _next),
        const SizedBox(height: 10),
        Text('Takes less than 1 minute ⚡', style: TextStyle(fontSize: 12, color: _muted)),
      ],
    );
  }

  // ── Step 1 ──
  Widget _storeStep() {
    final name = _storeName.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Center(child: Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [_green100, _green200], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(Icons.storefront, size: 40, color: _green),
        )),
        const SizedBox(height: 24),
        Center(child: Text("What's your store called?", textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _ink))),
        const SizedBox(height: 24),
        Text('STORE NAME', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.5, color: _ink)),
        const SizedBox(height: 8),
        TextField(
          controller: _storeName,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink),
          decoration: _fieldDeco('e.g. Brew & Go, Maya\'s Boutique…', active: name.isNotEmpty),
        ),
        if (name.isNotEmpty) Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(children: [
            Container(width: 20, height: 20, decoration: BoxDecoration(color: _green100, shape: BoxShape.circle), child: Icon(Icons.check, size: 12, color: _green)),
            const SizedBox(width: 8),
            Text('Nice name, $name!', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _green)),
          ]),
        ),
        const SizedBox(height: 40),
        _GreenButton(label: 'Continue', icon: Icons.arrow_forward_rounded, enabled: name.isNotEmpty, onTap: _next),
      ],
    );
  }

  // ── Step 2 ──
  Widget _salesStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Text('Any sales today?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _ink))),
        const SizedBox(height: 24),
        for (int i = 0; i < _sales.length; i++) _saleCard(i),
        const SizedBox(height: 12),
        Center(child: _pillButton('Add item', Icons.add, _green, _green50, _green200, () => setState(() => _sales.add(_SaleDraft())))),
        if (_saleTotal > 0) ...[
          const SizedBox(height: 12),
          _totalBanner("Today's Revenue", '${_sales.where((s) => s.line > 0).length} items', _fmt(_saleTotal), _green50, _green200, _greenText, false),
        ],
        const SizedBox(height: 20),
        _GreenButton(label: _hasSales ? 'Looking good' : 'Continue', icon: Icons.arrow_forward_rounded, onTap: _next),
        if (!_hasSales) Center(child: TextButton(onPressed: _next, child: Text('No sales yet — skip', style: TextStyle(color: _muted, fontWeight: FontWeight.w600)))),
      ],
    );
  }

  Widget _saleCard(int i) {
    final s = _sales[i];
    return Padding(
      padding: EdgeInsets.only(top: i > 0 ? 20 : 0),
      child: Container(
        decoration: i > 0 ? BoxDecoration(border: Border(top: BorderSide(color: _border))) : null,
        padding: EdgeInsets.only(top: i > 0 ? 20 : 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text('ITEM ${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: _muted)),
            const Spacer(),
            if (_sales.length > 1) InkWell(
              onTap: () => setState(() { _sales.removeAt(i).dispose(); }),
              child: Container(width: 20, height: 20, decoration: BoxDecoration(color: _mutedBg, shape: BoxShape.circle), child: Icon(Icons.close, size: 12, color: _muted)),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(controller: s.name, onChanged: (_) => setState(() {}),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink),
            decoration: _softField('What did you sell? (e.g. Coffee, Shirt…)', active: s.name.text.isNotEmpty)),
          const SizedBox(height: 12),
          TextField(controller: s.price, onChanged: (_) => setState(() {}), keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink),
            decoration: _softField('Price per unit', active: s.price.text.isNotEmpty, prefix: '\$')),
          const SizedBox(height: 12),
          Row(children: [
            _stepBtn('−', () => setState(() => s.qty = math.max(1, s.qty - 1))),
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Container(
                alignment: Alignment.center, height: 42,
                decoration: BoxDecoration(color: _mutedBg, borderRadius: BorderRadius.circular(12)),
                child: Text('${s.qty}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
              ),
            )),
            _stepBtn('+', () => setState(() => s.qty++)),
            const SizedBox(width: 6),
            Text('qty', style: TextStyle(fontSize: 12, color: _muted, fontWeight: FontWeight.w500)),
          ]),
          if (s.line > 0) Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(children: [
              Text('${s.qty} × ${_fmt(double.tryParse(s.price.text) ?? 0)}', style: TextStyle(fontSize: 12, color: _greenText)),
              const Spacer(),
              Text(_fmt(s.line), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _greenText)),
            ]),
          ),
        ]),
      ),
    );
  }

  // ── Step 3 ──
  Widget _expensesStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Text('Any expenses today?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _ink))),
        const SizedBox(height: 24),
        for (int i = 0; i < _exps.length; i++) _expCard(i),
        const SizedBox(height: 12),
        Center(child: _pillButton('Add expense', Icons.add, _red, _redBg, _redBorder, () => setState(() => _exps.add(_ExpDraft())))),
        if (_expTotal > 0) ...[
          const SizedBox(height: 12),
          _totalBanner('Total Spent Today', '${_exps.where((e) => e.value > 0).length} expenses', '−${_fmt(_expTotal)}', _redBg, AppColors.cFECACA, _red, true),
        ],
        const SizedBox(height: 20),
        _GreenButton(label: _hasExps ? 'Got it' : 'Continue', icon: Icons.arrow_forward_rounded, onTap: _next),
        if (!_hasExps) Center(child: TextButton(onPressed: _next, child: Text('No expenses today — skip', style: TextStyle(color: _muted, fontWeight: FontWeight.w600)))),
      ],
    );
  }

  Widget _expCard(int i) {
    final e = _exps[i];
    return Padding(
      padding: EdgeInsets.only(top: i > 0 ? 20 : 0),
      child: Container(
        decoration: i > 0 ? BoxDecoration(border: Border(top: BorderSide(color: _border))) : null,
        padding: EdgeInsets.only(top: i > 0 ? 20 : 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text('EXPENSE ${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: _muted)),
            const Spacer(),
            if (_exps.length > 1) InkWell(
              onTap: () => setState(() { _exps.removeAt(i).dispose(); }),
              child: Container(width: 20, height: 20, decoration: BoxDecoration(color: _mutedBg, shape: BoxShape.circle), child: Icon(Icons.close, size: 12, color: _muted)),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(controller: e.amount, onChanged: (_) => setState(() {}), keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _ink),
            decoration: _softField('0.00', active: e.amount.text.isNotEmpty, prefix: '\$', activeBorder: _redBorder)),
          const SizedBox(height: 12),
          Text('WHAT WAS IT FOR?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: _muted)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 2.6,
            children: [for (final cat in _expenseCats) _catPill(cat, e.cats.contains(cat), () => setState(() {
              e.cats.contains(cat) ? e.cats.remove(cat) : e.cats.add(cat);
            }))],
          ),
          if (e.valid) Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final cat in e.cats) Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: _catColor[cat]!.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(999)),
                child: Text('${_catIcon[cat]} $cat', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _catColor[cat])),
              ),
              Text('  −${_fmt(e.value)}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _red)),
            ]),
          ),
        ]),
      ),
    );
  }

  // ── Step 4 ──
  Widget _backupStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(child: Container(
          width: 80, height: 80,
          decoration: BoxDecoration(color: _blue50, borderRadius: BorderRadius.circular(20), border: Border.all(color: _blueBorder, width: 2)),
          child: Icon(Icons.shield_outlined, size: 40, color: _blue),
        )),
        const SizedBox(height: 20),
        Center(child: Text('One last thing', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _ink))),
        const SizedBox(height: 6),
        Center(child: Text('Cloud backup is optional — your data lives on your device by default.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: _muted))),
        const SizedBox(height: 24),
        InkWell(
          onTap: () => setState(() => _backup = !_backup),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _backup ? _green50 : AppColors.cF9FAFB,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _backup ? _green200 : _border, width: 2),
            ),
            child: Row(children: [
              Container(width: 36, height: 36, decoration: BoxDecoration(color: _green100, borderRadius: BorderRadius.all(Radius.circular(12))), child: Icon(Icons.lock_outline, size: 18, color: _green)),
              const SizedBox(width: 12),
              Expanded(child: Text('Enable Cloud Backup', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink))),
              _MiniSwitch(on: _backup),
            ]),
          ),
        ),
        if (_backup) ...[
          const SizedBox(height: 12),
          Text('EMAIL FOR BACKUP RECOVERY', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: _ink)),
          const SizedBox(height: 6),
          TextField(controller: _email, onChanged: (_) => setState(() {}), keyboardType: TextInputType.emailAddress,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink),
            decoration: _fieldDeco('your@email.com', active: _email.text.isNotEmpty, icon: Icons.mail_outline)),
          if (_email.text.trim().isEmpty) Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('⚠️ Email required to enable backup', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: _amber)),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _agreed ? _green50 : AppColors.cF9FAFB,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _agreed ? _green200 : _border, width: 1.5),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            InkWell(
              onTap: () => setState(() => _agreed = !_agreed),
              child: Container(
                width: 20, height: 20, margin: EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: _agreed ? _green : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _agreed ? _green : AppColors.cD1D5DB, width: 2),
                ),
                child: _agreed ? Icon(Icons.check, size: 12, color: Colors.white) : null,
              ),
            ),
            SizedBox(width: 12),
            Expanded(child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text("I agree to ShopTrack's ", style: TextStyle(fontSize: 12, height: 1.5, color: _muted)),
              GestureDetector(onTap: () => _showLegal(true), child: Text('Terms of Service', style: _linkStyle)),
              Text(' and ', style: TextStyle(fontSize: 12, height: 1.5, color: _muted)),
              GestureDetector(onTap: () => _showLegal(false), child: Text('Privacy Policy', style: _linkStyle)),
              Text('.', style: TextStyle(fontSize: 12, height: 1.5, color: _muted)),
            ])),
          ]),
        ),
        SizedBox(height: 20),
        _GreenButton(label: 'Go To App 🎉', enabled: _canFinish, onTap: _finish),
        SizedBox(height: 20),
      ],
    );
  }

  // ── Shared bits ──
  InputBorder _outline(Color c, [double w = 2]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));

  InputDecoration _fieldDeco(String hint, {bool active = false, IconData? icon}) => InputDecoration(
    hintText: hint, hintStyle: TextStyle(color: AppColors.c9CA3AF, fontWeight: FontWeight.w500),
    prefixIcon: icon == null ? null : Icon(icon, size: 18, color: _muted),
    filled: true, fillColor: active ? _green50 : Colors.white,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: _outline(active ? _green : _border), focusedBorder: _outline(_green), border: _outline(_border),
  );

  InputDecoration _softField(String hint, {bool active = false, String? prefix, Color activeBorder = const Color(0xFF16A34A)}) => InputDecoration(
    hintText: hint, hintStyle: TextStyle(color: AppColors.c9CA3AF, fontWeight: FontWeight.w500),
    prefixText: prefix, prefixStyle: TextStyle(color: active ? _green : _muted, fontWeight: FontWeight.w800, fontSize: 16),
    isDense: true, filled: true, fillColor: _mutedBg,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: _outline(active ? activeBorder : Colors.transparent, 1.5),
    focusedBorder: _outline(activeBorder, 1.5), border: _outline(Colors.transparent, 1.5),
  );

  Widget _stepBtn(String label, VoidCallback onTap) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(10),
    child: Container(width: 40, height: 40, alignment: Alignment.center,
      decoration: BoxDecoration(color: _mutedBg, borderRadius: BorderRadius.circular(10)),
      child: Text(label, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _ink))),
  );

  Widget _catPill(String cat, bool active, VoidCallback onTap) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(12),
    child: Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? _catColor[cat] : _mutedBg,
        borderRadius: BorderRadius.circular(12),
        border: active ? null : Border.all(color: _border),
      ),
      child: FittedBox(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_catIcon[cat]!, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 4),
          Text(cat, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : _muted)),
        ]),
      )),
    ),
  );

  Widget _pillButton(String label, IconData icon, Color fg, Color bg, Color border, VoidCallback onTap) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(999),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: Border.all(color: border)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: fg), const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
      ]),
    ),
  );

  Widget _totalBanner(String title, String sub, String amount, Color bg, Color border, Color color, bool neg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
    child: Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: color)),
        const SizedBox(height: 2),
        Text(sub, style: TextStyle(fontSize: 12, color: color.withValues(alpha: 0.75))),
      ]),
      const Spacer(),
      Text(amount, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
    ]),
  );

  void _showLegal(bool tos) {
    // Support address comes from the bundled .env, never hardcoded.
    final support = (dotenv.maybeGet('SUPPORT_EMAIL') ?? '').trim();
    final contact = support.isEmpty ? 'the address in your app store listing' : support;
    final sections = tos
        ? [
            ['1. Acceptance', 'By installing or using ShopTrack, you confirm you are at least 16 years old and agree to be bound by these terms.'],
            ['2. Use of Service', 'ShopTrack is for personal and small business use only. You may not use the app for illegal activity, fraud, or any purpose violating applicable law.'],
            ['3. Data Ownership', 'All business data you enter belongs entirely to you. We make no claim of ownership.'],
            ['4. Backup Service', 'Enabling cloud backup stores data on our encrypted servers. You can disable or delete it anytime.'],
            ['5. Limitation of Liability', 'ShopTrack is provided "as is." We are not liable for any business losses or data loss.'],
            ['6. Contact', 'Questions? Email us at $contact'],
          ]
        : [
            ['1. What We Collect', 'Only what is necessary: your email (if backup enabled), store name, and business records. We never collect payment info, location, or contacts.'],
            ['2. How We Use It', 'Your email is for account recovery only. Business data powers backup and restore exclusively.'],
    
            ['3. Data Sharing', 'We do not sell, rent, or share your data with any third party. Period.'],
            ['4. Your Rights', 'Export or delete your data anytime from app settings.'],
            ['5. Contact', 'Privacy questions? Email $contact'],
          ];
    showModalBottomSheet(
      context: context, backgroundColor: Colors.white, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(999)))),
            const SizedBox(height: 20),
            Text(tos ? 'Terms of Service' : 'Privacy Policy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
            const SizedBox(height: 16),
            for (final s in sections) Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s[0], style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 4),
                Text(s[1], style: TextStyle(fontSize: 14, height: 1.5, color: _muted)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

TextStyle get _linkStyle => TextStyle(fontSize: 12, height: 1.5, color: _green, fontWeight: FontWeight.w800, decoration: TextDecoration.underline);

// ── Gradient primary button ────────────────────────────────────
class _GreenButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool enabled;
  final VoidCallback onTap;
  const _GreenButton({required this.label, this.icon, this.enabled = true, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 56, alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: enabled ? LinearGradient(colors: [_greenDark, _greenMid, _greenBright]) : null,
              color: enabled ? null : AppColors.c9CA3AF,
              borderRadius: BorderRadius.circular(16),
              boxShadow: enabled ? [BoxShadow(color: _green.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 6))] : null,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
              if (icon != null) ...[const SizedBox(width: 8), Icon(icon, size: 20, color: Colors.white)],
            ]),
          ),
        ),
      ),
    );
  }
}

class _MiniSwitch extends StatelessWidget {
  final bool on;
  const _MiniSwitch({required this.on});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    width: 48, height: 26,
    decoration: BoxDecoration(color: on ? _green : AppColors.cD1D5DB, borderRadius: BorderRadius.circular(999)),
    child: AnimatedAlign(
      duration: const Duration(milliseconds: 200),
      alignment: on ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(width: 20, height: 20, margin: const EdgeInsets.all(3),
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
    ),
  );
}

// ── Floating bob animation ─────────────────────────────────────
class _FloatBob extends StatefulWidget {
  final Widget child;
  const _FloatBob({required this.child});
  @override
  State<_FloatBob> createState() => _FloatBobState();
}

class _FloatBobState extends State<_FloatBob> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3500))..repeat(reverse: true);
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) => Transform.translate(offset: Offset(0, -14 * Curves.easeInOut.transform(_c.value)), child: child),
    child: widget.child,
  );
}

// ── Decorative orb ─────────────────────────────────────────────
class _Orb extends StatelessWidget {
  final double? top, bottom, left, right;
  final double size;
  final Color color;
  final int period;
  const _Orb({this.top, this.bottom, this.left, this.right, required this.size, required this.color, required this.period});
  @override
  Widget build(BuildContext context) => Positioned(
    top: top, bottom: bottom, left: left, right: right,
    child: IgnorePointer(child: Container(width: size, height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle))),
  );
}

// ── Completion / celebration ───────────────────────────────────
class _DoneView extends StatefulWidget {
  const _DoneView();
  @override
  State<_DoneView> createState() => _DoneViewState();
}

class _DoneViewState extends State<_DoneView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();
  final _rnd = math.Random(7);

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Stack(alignment: Alignment.center, children: [
      // Confetti
      AnimatedBuilder(animation: _c, builder: (_, __) => Stack(children: [
        for (int i = 0; i < 26; i++) _particle(i),
      ])),
      Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 650), curve: Curves.elasticOut,
          builder: (_, v, __) => Transform.scale(scale: v, child: Container(
            width: 112, height: 112,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_green100, _green200], begin: Alignment.topLeft, end: Alignment.bottomRight),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: _green.withValues(alpha: 0.3), blurRadius: 40, offset: const Offset(0, 8))],
            ),
            child: Icon(Icons.check_circle_outline, size: 64, color: _green),
          )),
        ),
        const SizedBox(height: 24),
        Text("You're all set! 🎉", style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 8),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text('Your shop is ready to track every sale, expense, and credit.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5, color: _muted)),
        ),
        SizedBox(height: 32),
        Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(_green))),
          SizedBox(width: 10),
          Text('Opening your dashboard…', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _green)),
        ]),
      ]),
    ]);
  }

  Widget _particle(int i) {
    final colors = [_green, _greenBright, AppColors.c4ADE80, AppColors.cFDE68A, AppColors.cFBBF24, _green200];
    final size = 6.0 + (i * 7) % 10;
    final startX = (_rnd.nextDouble()) * MediaQuery.of(context).size.width;
    final delay = (i % 8) * 0.06;
    final t = ((_c.value - delay) / (1 - delay)).clamp(0.0, 1.0);
    return Positioned(
      left: startX,
      bottom: MediaQuery.of(context).size.height * 0.4 + t * 320,
      child: Opacity(
        opacity: 1 - t,
        child: Transform.rotate(
          angle: t * 6.28 * 2,
          child: Container(width: size, height: size,
            decoration: BoxDecoration(color: colors[i % colors.length], borderRadius: BorderRadius.circular(i % 3 == 0 ? size : 2))),
        ),
      ),
    );
  }
}
