import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/hexgen_button.dart';

const bookingPreviewVenue = (
  name: 'One6 sports arena',
  location: 'Shanthinagar, Bangalore',
  address: '123 Elm Street, Shanthinagar',
  image: 'assets/booking_stadium.jpg',
  startingPrice: 1500,
  offer: 'Save 20% on bookings of 2 hours or more, up to ₹2,400.',
  sports: {
    'Cricket': Icons.sports_cricket_rounded,
    'Basketball': Icons.sports_basketball_rounded,
  },
);

const _heading = TextStyle(
  color: AppTheme.navyBlue,
  fontSize: 14,
  fontWeight: FontWeight.w800,
);

const _body = TextStyle(color: AppTheme.slateBlue, fontSize: 12, height: 1.4);

class BookingVenuePreviewScreen extends StatefulWidget {
  const BookingVenuePreviewScreen({
    super.key,
    required this.favourite,
    this.initialSport,
  });

  final ValueNotifier<bool> favourite;
  final String? initialSport;

  @override
  State<BookingVenuePreviewScreen> createState() =>
      _BookingVenuePreviewScreenState();
}

class _BookingVenuePreviewScreenState extends State<BookingVenuePreviewScreen> {
  static const _amenities = [
    'Washroom',
    'Parking',
    'CCTV',
    'Changing room',
    'Flood lights',
    'Drinking water',
    'First aid kit',
  ];

  static const _venueRules = [
    (
      title: 'Box Cricket',
      rules: [
        'Wear sports shoes for grip and safety.',
        'Bats, balls and wickets are available.',
        'Footwear is required on the turf.',
      ],
    ),
    (
      title: 'Football',
      rules: ['Football boots are recommended. Metal studs are prohibited.'],
    ),
    (
      title: 'Cricket Nets',
      rules: [
        'Bring your own ball or use one from the venue.',
        'Up to 6 players can use each net.',
      ],
    ),
    (
      title: 'Bowling Machine',
      rules: [
        'Batters must wear a helmet.',
        'Up to 2 players can use each machine. Follow the facility staff’s instructions.',
      ],
    ),
  ];

  late String _selectedSport =
      bookingPreviewVenue.sports.containsKey(widget.initialSport)
          ? widget.initialSport!
          : bookingPreviewVenue.sports.keys.first;

  @override
  Widget build(BuildContext context) {
    const venue = bookingPreviewVenue;

    return _BookingPage(
      title: const _BookingBrand(),
      actionLabel: 'Book now!',
      onAction: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _BookingSlotsScreen(sport: _selectedSport),
        ),
      ),
      headerAction: ValueListenableBuilder(
        valueListenable: widget.favourite,
        builder: (context, isFavourite, _) => IconButton(
          tooltip: isFavourite
              ? 'Remove from favourites'
              : 'Save to favourites',
          icon: Icon(
            isFavourite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: AppTheme.electricBlue,
          ),
          onPressed: () => widget.favourite.value = !isFavourite,
        ),
      ),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 2,
            child: Image.asset(
              venue.image,
              fit: BoxFit.cover,
              semanticLabel: 'Floodlit cricket stadium',
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          venue.name,
          style: _heading.copyWith(fontSize: 21, letterSpacing: -0.4),
        ),
        const SizedBox(height: 8),
        const _InfoLine(
          icon: Icons.schedule_rounded,
          text: 'Open 6 AM – 12 AM',
        ),
        const SizedBox(height: 5),
        _InfoLine(icon: Icons.location_on_outlined, text: venue.address),
        const Divider(height: 28, color: AppTheme.cardBorderColor),
        const Text('Offers', style: _heading),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryCtaGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 15,
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.electricBlue,
                  child: Icon(Icons.local_offer_rounded, size: 16),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    venue.offer,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 28, color: AppTheme.cardBorderColor),
        const Text('Available Sports', style: _heading),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sport in venue.sports.entries)
              _buildSportChip(sport.key, sport.value),
          ],
        ),
        const Divider(height: 28, color: AppTheme.cardBorderColor),
        const Text('Amenities', style: _heading),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final amenity in _amenities) _BookingTag(label: amenity),
          ],
        ),
        const Divider(height: 28, color: AppTheme.cardBorderColor),
        const Text('About Venue', style: _heading),
        const SizedBox(height: 8),
        for (final section in _venueRules)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BookingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(section.title, style: _heading),
                  const SizedBox(height: 5),
                  for (final rule in section.rules)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text('• $rule', style: _body),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSportChip(String label, IconData icon) {
    final isSelected = _selectedSport == label;

    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 17,
        color: isSelected ? Colors.white : AppTheme.electricBlue,
      ),
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : AppTheme.navyBlue,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      showCheckmark: false,
      selected: isSelected,
      selectedColor: AppTheme.electricBlue,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected ? AppTheme.electricBlue : AppTheme.cardBorderColor,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onSelected: (_) => setState(() => _selectedSport = label),
    );
  }
}

class _BookingSlotsScreen extends StatefulWidget {
  const _BookingSlotsScreen({required this.sport});

  final String sport;

  @override
  State<_BookingSlotsScreen> createState() => _BookingSlotsScreenState();
}

class _BookingSlotsScreenState extends State<_BookingSlotsScreen> {
  static const _periods = [
    (label: 'Morning (6 AM – 12 PM)', start: 6),
    (label: 'Afternoon (12 PM – 6 PM)', start: 12),
    (label: 'Evening (6 PM – 12 AM)', start: 18),
  ];

  static const _bookedHours = {6, 8, 12, 17, 19, 22};
  final _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _date = _today;
  final _selectedHours = <int>{9};

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _today,
      lastDate: DateUtils.addDaysToDate(_today, 30),
    );
    if (!mounted || date == null) return;
    setState(() => _date = date);
  }

  void _openCheckout() {
    final hours = _selectedHours.toList()..sort();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _BookingCheckoutScreen(
          sport: widget.sport,
          date: _date,
          hours: hours,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);

    return _BookingPage(
      title: const _BookingBrand(),
      actionLabel: 'Book your slots',
      onAction: _selectedHours.isEmpty ? null : _openCheckout,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: _BookingTag(
            label: widget.sport,
            icon: bookingPreviewVenue.sports[widget.sport],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Select Date',
                style: TextStyle(
                  color: AppTheme.navyBlue,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.navyBlue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.circle, size: 8, color: Color(0xFFE0E6EF)),
                  SizedBox(width: 5),
                  Text(
                    'Booked',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _BookingCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            title: Text(localizations.formatFullDate(_date), style: _heading),
            trailing: const Icon(
              Icons.calendar_month_outlined,
              color: AppTheme.electricBlue,
            ),
            onTap: _pickDate,
          ),
        ),
        const SizedBox(height: 14),
        _BookingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Time', style: _heading),
              for (final (index, period) in _periods.indexed) ...[
                if (index > 0)
                  const Divider(height: 20, color: AppTheme.cardBorderColor)
                else
                  const SizedBox(height: 12),
                Text(period.label, style: _heading.copyWith(fontSize: 12)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    for (
                      var hour = period.start;
                      hour < period.start + 6;
                      hour++
                    )
                      _buildTimeChip(hour),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimeChip(int hour) {
    final isBooked = _bookedHours.contains(hour);
    final isSelected = _selectedHours.contains(hour);
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 54),
      child: FilterChip(
        label: Text(
          '$displayHour:00',
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.navyBlue,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        showCheckmark: false,
        selected: isSelected,
        selectedColor: AppTheme.electricBlue,
        disabledColor: const Color(0xFFE0E6EF),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        side: const BorderSide(color: AppTheme.cardBorderColor),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        onSelected: isBooked
            ? null
            : (selected) => setState(() {
                if (selected) {
                  _selectedHours.add(hour);
                } else {
                  _selectedHours.remove(hour);
                }
              }),
      ),
    );
  }
}

enum _PaymentMethod {
  upi('Any UPI', Icons.play_arrow_rounded, Color(0xFF7B35CA)),
  card('Credit/Debit card', Icons.credit_card_rounded, Color(0xFFD32883)),
  netBanking('NetBanking', Icons.account_balance_rounded, Color(0xFF7B35CA));

  const _PaymentMethod(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

class _BookingCheckoutScreen extends StatefulWidget {
  const _BookingCheckoutScreen({
    required this.sport,
    required this.date,
    required this.hours,
  });

  final String sport;
  final DateTime date;
  final List<int> hours;

  @override
  State<_BookingCheckoutScreen> createState() => _BookingCheckoutScreenState();
}

class _BookingCheckoutScreenState extends State<_BookingCheckoutScreen> {
  _PaymentMethod _paymentMethod = _PaymentMethod.card;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatMediumDate(widget.date);
    final times = widget.hours
        .map((hour) => TimeOfDay(hour: hour, minute: 0).format(context))
        .join(', ');
    final amount = bookingPreviewVenue.startingPrice * widget.hours.length;
    const tax = 30;
    String rupees(int value) => '₹ ${localizations.formatDecimal(value)}';

    return _BookingPage(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Checkout'),
          Text(
            '${bookingPreviewVenue.name}, Bangalore',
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
      onAction: () => ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('End of booking preview.'))),
      children: [
        const _BookingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Contact details', style: _heading),
              SizedBox(height: 10),
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.iceBlue,
                    foregroundColor: AppTheme.electricBlue,
                    child: Icon(Icons.person_outline_rounded, size: 19),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Rahul Kumar', style: _heading),
                        Text('+91 00000 00000', style: _body),
                        Text('rahul@example.com', style: _body),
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
        _BookingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${widget.sport} · $date · $times', style: _body),
              const Divider(height: 16, color: AppTheme.cardBorderColor),
              _AmountLine(label: 'Booking amount', amount: rupees(amount)),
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
    return _BookingCard(
      padding: EdgeInsets.zero,
      child: RadioGroup<_PaymentMethod>(
        groupValue: _paymentMethod,
        onChanged: (method) {
          if (method != null) setState(() => _paymentMethod = method);
        },
        child: Column(
          children: [
            for (final method in _PaymentMethod.values) ...[
              RadioListTile<_PaymentMethod>(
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
              if (method == _PaymentMethod.card && _paymentMethod == method)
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

class _BookingPage extends StatelessWidget {
  const _BookingPage({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.children,
    this.centerTitle = true,
    this.headerAction,
    this.actionIcon,
    this.actionNote,
  });

  final Widget title;
  final bool centerTitle;
  final Widget? headerAction;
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
        actions: [?headerAction],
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

class _BookingBrand extends StatelessWidget {
  const _BookingBrand();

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

class _BookingCard extends StatelessWidget {
  const _BookingCard({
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

class _BookingTag extends StatelessWidget {
  const _BookingTag({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: AppTheme.standardCardDecoration(
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 17, color: AppTheme.electricBlue),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.navyBlue,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.electricBlue),
        const SizedBox(width: 6),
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
