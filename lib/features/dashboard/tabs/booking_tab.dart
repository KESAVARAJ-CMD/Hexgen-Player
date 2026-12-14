import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hexgen_button.dart';
import '../../booking/booking_preview_screen.dart';

enum _BookingSection { venues, events, deals }

class BookingIntegrationTab extends StatefulWidget {
  const BookingIntegrationTab({super.key});

  @override
  State<BookingIntegrationTab> createState() => _BookingIntegrationTabState();
}

class _BookingIntegrationTabState extends State<BookingIntegrationTab>
    with SingleTickerProviderStateMixin {
  late final _sections = TabController(
    length: _BookingSection.values.length,
    vsync: this,
  );
  final _favourite = ValueNotifier(false);
  String _query = '';
  String _sport = '';
  bool _favouritesOnly = false;

  @override
  void dispose() {
    _sections.dispose();
    _favourite.dispose();
    super.dispose();
  }

  void _openVenue() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingVenuePreviewScreen(
          favourite: _favourite,
          initialSport: _sport.isEmpty ? null : _sport,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    onChanged: (value) {
                      setState(() => _query = value.trim().toLowerCase());
                    },
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search for venues...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppTheme.electricBlue,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildFilters(),
                ],
              ),
            ),
            Material(
              color: Colors.white,
              child: TabBar(
                controller: _sections,
                labelColor: AppTheme.electricBlue,
                unselectedLabelColor: AppTheme.slateBlue,
                indicatorColor: AppTheme.electricBlue,
                dividerColor: AppTheme.cardBorderColor,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                tabs: const [
                  Tab(text: 'Venues'),
                  Tab(text: 'Events'),
                  Tab(text: 'Deals'),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
              child: ListenableBuilder(
                listenable: _sections,
                builder: (context, _) =>
                    switch (_BookingSection.values[_sections.index]) {
                      _BookingSection.venues => _buildVenues(),
                      _BookingSection.events => const _BookingListItem(
                        icon: Icons.emoji_events_outlined,
                        title: 'Weekend Box Cricket',
                        description: 'Saturday, 9 AM · One6 sports arena',
                      ),
                      _BookingSection.deals => _BookingListItem(
                        icon: Icons.local_offer_outlined,
                        title: '20% off at One6 sports arena',
                        description: bookingPreviewVenue.offer,
                      ),
                    },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 8),
      child: Row(
        children: [
          const Icon(
            Icons.location_on_rounded,
            color: AppTheme.electricBlue,
            size: 20,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              bookingPreviewVenue.location,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.navyBlue,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        PopupMenuButton<String>(
          tooltip: 'Filter by sport',
          initialValue: _sport,
          onSelected: (sport) {
            setState(() => _sport = sport);
            _sections.animateTo(_BookingSection.venues.index);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: '', child: Text('All sports')),
            for (final sport in bookingPreviewVenue.sports.keys)
              PopupMenuItem(value: sport, child: Text(sport)),
          ],
          child: _FilterLabel(
            label: _sport.isEmpty ? 'Sport & Availability' : _sport,
            dropdown: true,
          ),
        ),
        PopupMenuButton<bool>(
          tooltip: 'Filter favourites',
          initialValue: _favouritesOnly,
          onSelected: (selected) {
            setState(() => _favouritesOnly = selected);
            _sections.animateTo(_BookingSection.venues.index);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: false, child: Text('All venues')),
            PopupMenuItem(value: true, child: Text('Favourites only')),
          ],
          child: _FilterLabel(
            label: _favouritesOnly ? 'Favourites only' : 'Favourites',
            dropdown: true,
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            FocusScope.of(context).unfocus();
            _sections.animateTo(_BookingSection.deals.index);
          },
          child: const _FilterLabel(label: 'Offers'),
        ),
      ],
    );
  }

  Widget _buildVenues() {
    const venue = bookingPreviewVenue;
    final queryMatches =
        '${venue.name} ${venue.location} ${venue.sports.keys.join(' ')}'
            .toLowerCase()
            .contains(_query);
    final sportMatches = _sport.isEmpty || venue.sports.containsKey(_sport);

    return ValueListenableBuilder(
      valueListenable: _favourite,
      builder: (context, isFavourite, _) {
        if (_favouritesOnly && !isFavourite) {
          return const _BookingListItem(
            icon: Icons.favorite_border_rounded,
            title: 'No favourites yet',
            description: 'Save a venue from its details page.',
          );
        }
        if (!queryMatches || !sportMatches) {
          return const _BookingListItem(
            icon: Icons.search_off_rounded,
            title: 'No matching venues',
            description: 'Try a different search or sport.',
          );
        }
        return _VenueCard(onBook: _openVenue);
      },
    );
  }
}

class _FilterLabel extends StatelessWidget {
  const _FilterLabel({required this.label, this.dropdown = false});

  final String label;
  final bool dropdown;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryCtaGradient,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (dropdown) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: Colors.white,
            ),
          ],
        ],
      ),
    );
  }
}

class _VenueCard extends StatelessWidget {
  const _VenueCard({required this.onBook});

  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    const venue = bookingPreviewVenue;
    final price = MaterialLocalizations.of(
      context,
    ).formatDecimal(venue.startingPrice);

    return Material(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppTheme.cardBorderColor),
      ),
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      child: InkWell(
        onTap: onBook,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  venue.image,
                  width: 74,
                  height: 74,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      venue.name,
                      style: const TextStyle(
                        color: AppTheme.navyBlue,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      venue.location,
                      style: const TextStyle(
                        color: AppTheme.slateBlue,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '₹ $price onwards',
                      style: const TextStyle(
                        color: AppTheme.electricBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              HexgenButton(
                text: 'Book',
                onPressed: onBook,
                isFullWidth: false,
                borderRadius: 10,
                fontSize: 11,
                height: 40,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingListItem extends StatelessWidget {
  const _BookingListItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppTheme.cardBorderColor),
      ),
      tileColor: Colors.white,
      leading: Icon(icon, color: AppTheme.electricBlue),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: AppTheme.navyBlue,
        ),
      ),
      subtitle: Text(
        description,
        style: const TextStyle(fontSize: 12, color: AppTheme.slateBlue),
      ),
    );
  }
}
