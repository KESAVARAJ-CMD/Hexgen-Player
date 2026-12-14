import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/hexgen_button.dart';

const _heading = TextStyle(
  color: AppTheme.navyBlue,
  fontSize: 14,
  fontWeight: FontWeight.w800,
);

const _body = TextStyle(color: AppTheme.slateBlue, fontSize: 12, height: 1.4);

class _ReviewPack {
  const _ReviewPack({
    required this.reviews,
    required this.price,
    required this.perReviewLabel,
    this.badge,
    this.isPopular = false,
  });

  final int reviews;
  final int price;
  final String perReviewLabel;
  final String? badge;
  final bool isPopular;

  String get title => '$reviews Reviews';
  String get subtitle => '$reviews Ball / Video Reviews';
}

const _reviewPacks = [
  _ReviewPack(
    reviews: 10,
    price: 999,
    perReviewLabel: '₹100 / review',
  ),
  _ReviewPack(
    reviews: 20,
    price: 1799,
    perReviewLabel: '₹90 / review',
    badge: 'MOST POPULAR',
    isPopular: true,
  ),
  _ReviewPack(
    reviews: 50,
    price: 3999,
    perReviewLabel: '₹80 / review',
    badge: 'BEST VALUE',
  ),
];

/// Demo layout for review-based player subscription packs (10, 20, 50 reviews).
class ReviewSubscriptionPreviewScreen extends StatefulWidget {
  const ReviewSubscriptionPreviewScreen({
    super.key,
    this.playerName = 'Player',
  });

  final String playerName;

  @override
  State<ReviewSubscriptionPreviewScreen> createState() =>
      _ReviewSubscriptionPreviewScreenState();
}

class _ReviewSubscriptionPreviewScreenState
    extends State<ReviewSubscriptionPreviewScreen> {
  int _selectedIndex = 1;

  void _openCheckout() {
    final pack = _reviewPacks[_selectedIndex];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ReviewSubscriptionCheckoutScreen(
          pack: pack,
          playerName: widget.playerName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final selectedPack = _reviewPacks[_selectedIndex];
    String rupees(int value) => '₹ ${localizations.formatDecimal(value)}';

    return _SubscriptionPage(
      title: const _SubscriptionBrand(),
      actionLabel: 'Continue • ${rupees(selectedPack.price)}',
      actionNote: '1 ball or 1 video clip = 1 coach review',
      onAction: _openCheckout,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryCtaGradient,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.electricBlue,
                  child: Icon(Icons.workspace_premium_rounded, size: 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Coach Review Subscription',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Pay by review count — send ball videos to verified coaches anytime.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Choose Review Pack', style: _heading),
        const SizedBox(height: 4),
        const Text(
          'Select how many coach reviews you want to unlock',
          style: _body,
        ),
        const SizedBox(height: 10),
        for (int i = 0; i < _reviewPacks.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildPackCard(
            pack: _reviewPacks[i],
            priceLabel: rupees(_reviewPacks[i].price),
            isSelected: _selectedIndex == i,
            onTap: () => setState(() => _selectedIndex = i),
          ),
        ],
        const SizedBox(height: 16),
        const _SubscriptionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('How Reviews Work', style: _heading),
              SizedBox(height: 10),
              _FeatureLine(
                icon: Icons.sports_cricket_rounded,
                text: '1 Ball / 1 Video Clip = 1 Review credit',
              ),
              SizedBox(height: 8),
              _FeatureLine(
                icon: Icons.accessibility_new_rounded,
                text: 'Frame-by-frame biomechanics & pose breakdown',
              ),
              SizedBox(height: 8),
              _FeatureLine(
                icon: Icons.record_voice_over_rounded,
                text: 'Coach voice notes, observations & drill plan',
              ),
              SizedBox(height: 8),
              _FeatureLine(
                icon: Icons.verified_rounded,
                text: 'Use credits across any verified coach on Hexgen',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPackCard({
    required _ReviewPack pack,
    required String priceLabel,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected ? const Color(0xFFF0F7FF) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected ? AppTheme.electricBlue : AppTheme.cardBorderColor,
          width: isSelected ? 1.6 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: isSelected
                    ? AppTheme.electricBlue
                    : const Color(0xFF94A3B8),
                size: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          pack.title,
                          style: _heading.copyWith(fontSize: 15),
                        ),
                        if (pack.badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: pack.isPopular
                                  ? AppTheme.electricBlue
                                  : AppTheme.navyBlue,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              pack.badge!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${pack.subtitle} • ${pack.perReviewLabel}',
                      style: _body,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                priceLabel,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: isSelected
                      ? AppTheme.electricBlue
                      : AppTheme.navyBlue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _SubscriptionPaymentMethod {
  upi('Any UPI', Icons.play_arrow_rounded, Color(0xFF7B35CA)),
  card('Credit/Debit card', Icons.credit_card_rounded, Color(0xFFD32883)),
  netBanking('NetBanking', Icons.account_balance_rounded, Color(0xFF7B35CA));

  const _SubscriptionPaymentMethod(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

class _ReviewSubscriptionCheckoutScreen extends StatefulWidget {
  const _ReviewSubscriptionCheckoutScreen({
    required this.pack,
    required this.playerName,
  });

  final _ReviewPack pack;
  final String playerName;

  @override
  State<_ReviewSubscriptionCheckoutScreen> createState() =>
      _ReviewSubscriptionCheckoutScreenState();
}

class _ReviewSubscriptionCheckoutScreenState
    extends State<_ReviewSubscriptionCheckoutScreen> {
  _SubscriptionPaymentMethod _paymentMethod = _SubscriptionPaymentMethod.card;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final amount = widget.pack.price;
    const tax = 30;
    String rupees(int value) => '₹ ${localizations.formatDecimal(value)}';
    final displayName =
        widget.playerName.trim().isNotEmpty ? widget.playerName.trim() : 'Player';

    return _SubscriptionPage(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Checkout'),
          Text(
            '${widget.pack.title} • Coach Review Pack',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _body,
          ),
        ],
      ),
      centerTitle: false,
      actionLabel: 'Proceed to pay',
      actionIcon: Icons.lock_outline_rounded,
      actionNote: 'Demo checkout',
      onAction: () => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End of subscription preview.')),
      ),
      children: [
        _SubscriptionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Player details', style: _heading),
              const SizedBox(height: 10),
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppTheme.iceBlue,
                    foregroundColor: AppTheme.electricBlue,
                    child: Icon(Icons.person_outline_rounded, size: 19),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(displayName, style: _heading),
                        Text(widget.pack.subtitle, style: _body),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text('Payment options', style: _heading),
        const SizedBox(height: 8),
        _buildPaymentOptions(),
        const SizedBox(height: 14),
        _SubscriptionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.pack.title} (${widget.pack.perReviewLabel})',
                style: _body,
              ),
              const Divider(height: 16, color: AppTheme.cardBorderColor),
              _AmountLine(label: 'Subscription pack', amount: rupees(amount)),
              const SizedBox(height: 4),
              _AmountLine(label: 'Tax', amount: rupees(tax)),
              const Divider(height: 16, color: AppTheme.cardBorderColor),
              _AmountLine(label: 'Total amount', amount: rupees(amount + tax)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentOptions() {
    return _SubscriptionCard(
      padding: EdgeInsets.zero,
      child: RadioGroup<_SubscriptionPaymentMethod>(
        groupValue: _paymentMethod,
        onChanged: (method) {
          if (method != null) setState(() => _paymentMethod = method);
        },
        child: Column(
          children: [
            for (final method in _SubscriptionPaymentMethod.values) ...[
              RadioListTile<_SubscriptionPaymentMethod>(
                value: method,
                controlAffinity: ListTileControlAffinity.trailing,
                title: Text(method.label, style: _heading),
                activeColor: AppTheme.electricBlue,
                dense: true,
                secondary: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: method.color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(method.icon, size: 16, color: method.color),
                ),
              ),
              if (method == _SubscriptionPaymentMethod.card &&
                  _paymentMethod == method)
                const ColoredBox(
                  color: Color(0xFFF4F8FC),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _SampleField(
                                label: 'Name on card',
                                value: 'Rahul Kumar',
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: _SampleField(
                                label: 'Expiry',
                                value: '09 / 29',
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _SampleField(
                                label: 'Card number',
                                value: '•••• 4242',
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: _SampleField(label: 'CVV', value: '•••'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SubscriptionPage extends StatelessWidget {
  const _SubscriptionPage({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.children,
    this.centerTitle = true,
    this.actionIcon,
    this.actionNote,
  });

  final Widget title;
  final bool centerTitle;
  final String actionLabel;
  final String? actionNote;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: title,
        centerTitle: centerTitle,
        titleSpacing: centerTitle ? null : 0,
        toolbarHeight: 64,
        backgroundColor: AppTheme.iceBlue,
        surfaceTintColor: Colors.transparent,
        leading: const BackButton(color: AppTheme.navyBlue),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                      children: children,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                    child: Column(
                      children: [
                        if (actionNote != null) ...[
                          Text(actionNote!, style: _body),
                          const SizedBox(height: 6),
                        ],
                        HexgenButton(
                          text: actionLabel,
                          icon: actionIcon,
                          onPressed: onAction,
                          height: 48,
                          borderRadius: 28,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SubscriptionBrand extends StatelessWidget {
  const _SubscriptionBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/logo.png',
          width: 25,
          height: 25,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 5),
        const Flexible(
          child: Text('HEXGEN PLAYER', overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppTheme.cardBorderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.electricBlue),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: _body)),
      ],
    );
  }
}

class _SampleField extends StatelessWidget {
  const _SampleField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: _body),
        const SizedBox(height: 3),
        DecoratedBox(
          decoration: AppTheme.standardCardDecoration(
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [],
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(value, style: _heading.copyWith(fontSize: 12)),
          ),
        ),
      ],
    );
  }
}

class _AmountLine extends StatelessWidget {
  const _AmountLine({required this.label, required this.amount});

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: _heading.copyWith(fontSize: 12))),
        Text(amount, style: _heading),
      ],
    );
  }
}
