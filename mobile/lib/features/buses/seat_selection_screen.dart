import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/travel_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class SeatSelectionScreen extends ConsumerStatefulWidget {
  final BusScheduleModel schedule;

  const SeatSelectionScreen({super.key, required this.schedule});

  @override
  ConsumerState<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends ConsumerState<SeatSelectionScreen> {
  bool _loading = true;
  String? _error;
  List<BusSeatModel> _seats = [];
  final Set<String> _selectedIds = {};
  String _selectedDeck = 'lower'; // lower | upper for sleeper

  @override
  void initState() {
    super.initState();
    _loadSeats();
  }

  Future<void> _loadSeats() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final res = await client.dio.get('/buses/${widget.schedule.id}/seats');
      final list = (res.data['data']['seats'] as List<dynamic>)
          .map((e) => BusSeatModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _seats = list;
        _selectedIds.removeWhere((id) {
          final seat = list.where((s) => s.id == id).firstOrNull;
          return seat == null || seat.status != 'available';
        });
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = client.parseError(e).message;
        _loading = false;
      });
    }
  }

  List<BusSeatModel> get _selectedSeats =>
      _seats.where((s) => _selectedIds.contains(s.id)).toList();

  int get _selectedTotal =>
      _selectedSeats.fold(0, (sum, s) => sum + s.pricePkr);

  void _toggleSeat(BusSeatModel seat) {
    if (seat.status != 'available') return;
    setState(() {
      if (_selectedIds.contains(seat.id)) {
        _selectedIds.remove(seat.id);
      } else {
        if (_selectedIds.length >= 6) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Maximum 6 seats can be booked at once.')),
          );
          return;
        }
        _selectedIds.add(seat.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final isSleeper = widget.schedule.bus.busType == 'Sleeper' ||
        widget.schedule.bus.layoutType == 'sleeper_2x1';
    final deckSeats = isSleeper
        ? _seats.where((seat) => seat.deck == _selectedDeck).toList()
        : _seats;

    final Map<int, List<BusSeatModel>> rowsMap = {};
    for (final seat in deckSeats) {
      rowsMap.putIfAbsent(seat.row, () => []).add(seat);
    }
    final sortedRows = rowsMap.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.selectSeats, style: const TextStyle(fontSize: 17)),
            Text(
              '${s.cityName(widget.schedule.route.originCity)} → ${s.cityName(widget.schedule.route.destinationCity)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadSeats),
        ],
      ),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(20), child: ShimmerCardList(count: 3))
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _loadSeats)
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _LegendItem(color: Colors.white, border: AppColors.borderLight, label: s.available),
                          _LegendItem(color: AppColors.royalBlue, border: AppColors.royalBlue, label: s.selected),
                          _LegendItem(color: const Color(0xFFCBD5E1), border: const Color(0xFF94A3B8), label: s.booked),
                        ],
                      ),
                    ),
                    if (isSleeper)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        child: SegmentedButton<String>(
                          segments: [
                            ButtonSegment(value: 'lower', label: Text(s.lowerBerth)),
                            ButtonSegment(value: 'upper', label: Text(s.upperBerth)),
                          ],
                          selected: {_selectedDeck},
                          onSelectionChanged: (sel) => setState(() => _selectedDeck = sel.first),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        child: ResponsiveCenter(
                          maxWidth: 620,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        isSleeper
                                            ? '${_selectedDeck.toUpperCase()} DECK'
                                            : 'CABIN LAYOUT',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const Row(
                                        children: [
                                          Icon(Icons.album_outlined,
                                              size: 22, color: AppColors.textSecondary),
                                          SizedBox(width: 4),
                                          Text('Driver', style: TextStyle(fontSize: 11)),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 22),
                                  ...sortedRows.map((rowNum) {
                                    final rowSeats = rowsMap[rowNum]!
                                      ..sort((a, b) => a.column.compareTo(b.column));
                                    if (isSleeper) {
                                      final single = rowSeats.where((s) => s.column == 1).firstOrNull;
                                      final dbl = rowSeats.where((s) => s.column == 2).firstOrNull;
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: Row(
                                          children: [
                                            if (single != null)
                                              Expanded(
                                                flex: 2,
                                                child: _SleeperBerthTile(
                                                  seat: single,
                                                  selected: _selectedIds.contains(single.id),
                                                  onTap: () => _toggleSeat(single),
                                                ),
                                              ),
                                            const SizedBox(width: 18),
                                            if (dbl != null)
                                              Expanded(
                                                flex: 3,
                                                child: _SleeperBerthTile(
                                                  seat: dbl,
                                                  selected: _selectedIds.contains(dbl.id),
                                                  onTap: () => _toggleSeat(dbl),
                                                ),
                                              ),
                                          ],
                                        ),
                                      );
                                    }

                                    final splitIdx = rowSeats.length == 3 ? 1 : 2;
                                    final left = rowSeats.take(splitIdx).toList();
                                    final right = rowSeats.skip(splitIdx).toList();

                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: left
                                                  .map(
                                                    (s) => Padding(
                                                      padding: const EdgeInsets.only(right: 10),
                                                      child: _CoachSeatTile(
                                                        seat: s,
                                                        selected: _selectedIds.contains(s.id),
                                                        onTap: () => _toggleSeat(s),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 10),
                                              child: Text(
                                                '$rowNum',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                            Row(
                                              children: right
                                                  .map(
                                                    (s) => Padding(
                                                      padding: const EdgeInsets.only(left: 10),
                                                      child: _CoachSeatTile(
                                                        seat: s,
                                                        selected: _selectedIds.contains(s.id),
                                                        onTap: () => _toggleSeat(s),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(top: BorderSide(color: AppColors.borderLight)),
          ),
          child: ResponsiveCenter(
            maxWidth: 620,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedSeats.isEmpty
                            ? s.t('کوئی سیٹ منتخب نہیں', 'No seats selected')
                            : '${s.seats}: ${_selectedSeats.map((seat) => seat.seatNumber).join(', ')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        AppFormatters.pkr(_selectedTotal),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.royalBlue,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 170),
                    child: AppPrimaryButton(
                      label: s.t('آگے بڑھیں', 'Continue'),
                      onPressed: _selectedSeats.isEmpty
                          ? null
                          : () => Navigator.of(context).pushNamed(
                                AppRoutes.passengerDetails,
                                arguments: {
                                  'schedule': widget.schedule,
                                  'seats': _selectedSeats,
                                },
                              ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final Color border;
  final String label;

  const _LegendItem({required this.color, required this.border, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: border),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _CoachSeatTile extends StatelessWidget {
  final BusSeatModel seat;
  final bool selected;
  final VoidCallback onTap;

  const _CoachSeatTile({required this.seat, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final booked = seat.status != 'available';
    final bg = booked
        ? const Color(0xFFCBD5E1)
        : selected
            ? AppColors.royalBlue
            : Theme.of(context).cardColor;
    final fg = booked
        ? const Color(0xFF64748B)
        : selected
            ? Colors.white
            : Theme.of(context).textTheme.bodyMedium?.color;

    return InkWell(
      onTap: booked ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 56,
        height: 54,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.royalBlue : AppColors.borderLight,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              seat.seatNumber,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: fg),
            ),
            Text(
              seat.seatType == 'window' ? 'Win' : 'Aisle',
              style: TextStyle(fontSize: 9, color: fg?.withValues(alpha: 0.78)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SleeperBerthTile extends StatelessWidget {
  final BusSeatModel seat;
  final bool selected;
  final VoidCallback onTap;

  const _SleeperBerthTile({required this.seat, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final booked = seat.status != 'available';
    final isDouble = seat.seatType == 'double_sleeper';
    final bg = booked
        ? const Color(0xFFCBD5E1)
        : selected
            ? AppColors.royalBlue
            : Theme.of(context).cardColor;
    final fg = booked
        ? const Color(0xFF64748B)
        : selected
            ? Colors.white
            : Theme.of(context).textTheme.bodyMedium?.color;

    return InkWell(
      onTap: booked ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.royalBlue : AppColors.borderLight,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  seat.seatNumber,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: fg),
                ),
                Icon(Icons.bed_rounded, size: 16, color: fg),
              ],
            ),
            Text(
              '${isDouble ? 'Double' : 'Single'} • ${AppFormatters.pkr(seat.pricePkr)}',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}
