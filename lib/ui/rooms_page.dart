import 'package:flutter/material.dart';

import '../models.dart';
import '../state.dart';
import 'common.dart';
import 'kit.dart';
import 'motion.dart';
import 'teachers_page.dart' show confirmAndDelete;

class RoomsPage extends StatefulWidget {
  const RoomsPage({super.key});

  @override
  State<RoomsPage> createState() => _RoomsPageState();
}

class _RoomsPageState extends State<RoomsPage> {
  static const _perPage = 6;
  String _query = '';
  String? _status;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    if (app.pendingAction == 'add') {
      app.pendingAction = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openForm(null));
    }
  }

  void _openForm(Room? r) => showBubbleDialog(context, (_) => RoomForm(r));

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1200;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final q = _query.toLowerCase();
        final status = {for (final r in app.rooms) r.id: app.roomStatus(r)};
        final rows = app.rooms
            .where(
              (r) =>
                  (_status == null || status[r.id] == _status) &&
                  (q.isEmpty ||
                      '${r.number} ${r.location} ${r.type}'
                          .toLowerCase()
                          .contains(q)),
            )
            .toList();
        final pages = (rows.length / _perPage).ceil();
        final page = _page.clamp(0, pages == 0 ? 0 : pages - 1);
        final shown = rows.skip(page * _perPage).take(_perPage).toList();

        final table = Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SearchBox(
                    hint: 'Search rooms by name or location…',
                    width: 320,
                    onChanged: (v) => setState(() {
                      _query = v;
                      _page = 0;
                    }),
                  ),
                  FilterBox<String>(
                    label: 'Status',
                    allLabel: 'All status',
                    width: 170,
                    value: _status,
                    items: const [
                      ('Available', 'Available'),
                      ('In Use', 'In Use'),
                      ('Maintenance', 'Maintenance'),
                    ],
                    onChanged: (v) => setState(() {
                      _status = v;
                      _page = 0;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: BubbleTable(
                    minWidth: 640,
                    pageKey: '$page$_query$_status',
                    columns: const [
                      Col('Room', flex: 3),
                      Col('Capacity', flex: 2),
                      Col('Status', flex: 3),
                      Col('Location', flex: 4),
                      Col('Actions', flex: 2),
                    ],
                    empty: const EmptyState(
                      icon: Icons.meeting_room_rounded,
                      title: 'No rooms found',
                    ),
                    rows: [
                      for (final r in shown)
                        Row2(key: ValueKey('room_${r.id}'), [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.number,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                r.type,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${r.capacity}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          StatusChip(status[r.id]!),
                          Text(r.location),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SquareIconButton(
                                icon: Icons.edit_rounded,
                                tooltip: 'Edit',
                                onTap: () => _openForm(r),
                              ),
                              SquareIconButton(
                                icon: Icons.delete_rounded,
                                tooltip: 'Delete',
                                color: AppColors.danger,
                                onTap: () => confirmAndDelete(
                                  context,
                                  what: 'Room ${r.number}',
                                  column: 'room_id',
                                  id: r.id!,
                                  delete: () => app.db.deleteRoom(r.id!),
                                ),
                              ),
                            ],
                          ),
                        ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Pager(
                page: page,
                perPage: _perPage,
                total: rows.length,
                noun: 'rooms',
                onPage: (p) => setState(() => _page = p),
              ),
            ],
          ),
        );

        final side = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PopIn(
              delay: const Duration(milliseconds: 200),
              child: _UtilizationCard(status: status),
            ),
            const SizedBox(height: 16),
            PopIn(
              delay: const Duration(milliseconds: 350),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.blush.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.blush.withValues(alpha: 0.25),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_rounded, color: AppColors.blush),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Keep room information up to date to prevent scheduling conflicts.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

        return PageScaffold(
          title: 'Rooms',
          subtitle: 'Search, manage and monitor all campus rooms and their availability.',
          actions: [
            BubbleButton(
              key: const Key('add_Rooms'),
              label: 'Add Room',
              icon: Icons.add_rounded,
              onPressed: () => _openForm(null),
            ),
          ],
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SizedBox(height: double.infinity, child: table),
                    ),
                    const SizedBox(width: 18),
                    SizedBox(width: 300, child: side),
                  ],
                )
              : ListView(
                  children: [
                    SizedBox(height: 620, child: table),
                    const SizedBox(height: 16),
                    side,
                  ],
                ),
        );
      },
    );
  }
}

class _UtilizationCard extends StatelessWidget {
  const _UtilizationCard({required this.status});
  final Map<int?, String> status;

  @override
  Widget build(BuildContext context) {
    final counts = {
      for (final s in ['Available', 'In Use', 'Maintenance'])
        s: status.values.where((v) => v == s).length,
    };
    final total = app.rooms.length;
    final pct = (app.roomUtilization * 100).round();
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Room Utilization',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const Text(
            'Booked hours this week',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Center(
            child: DonutChart(
              size: 170,
              segments: [
                for (final e in counts.entries)
                  (e.value.toDouble(), StatusChip.colorOf(e.key)),
              ],
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: pct.toDouble()),
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => Text(
                      '${v.round()}%',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                  const Text(
                    'utilized',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          for (final e in counts.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: StatusChip.colorOf(e.key),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(e.key)),
                  Text(
                    '${e.value} (${total == 0 ? 0 : (e.value * 100 / total).round()}%)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          const Divider(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Rooms',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '$total',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RoomForm extends StatefulWidget {
  const RoomForm(this.room, {super.key});
  final Room? room;
  @override
  State<RoomForm> createState() => _RoomFormState();
}

class _RoomFormState extends State<RoomForm> {
  late final _number = TextEditingController(text: widget.room?.number);
  late String _building = widget.room?.building ?? kBuildings.first;
  late int _floor = widget.room?.floor ?? 1;
  late final _capacity = TextEditingController(
    text: '${widget.room?.capacity ?? 40}',
  );
  late String _type = widget.room?.type ?? kRoomTypes.first;
  late String _status = widget.room?.status ?? 'Available';

  @override
  Widget build(BuildContext context) {
    return FormDialog(
      title: widget.room == null ? 'Add Room' : 'Edit Room',
      icon: Icons.meeting_room_rounded,
      fields: [
        textField(
          _number,
          'Room Number (e.g. A105)',
          key: const Key('room_number'),
        ),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: dropdown<String>(
                label: 'Building',
                value: _building,
                items: [for (final b in kBuildings) (b, b)],
                onChanged: (v) => setState(() => _building = v ?? _building),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: dropdown<int>(
                label: 'Floor',
                value: _floor,
                items: [for (var f = 1; f <= 5; f++) (f, 'Floor $f')],
                onChanged: (v) => _floor = v ?? _floor,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: dropdown<String>(
                label: 'Room Type',
                value: _type,
                items: [for (final t in kRoomTypes) (t, t)],
                onChanged: (v) => _type = v ?? _type,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: textField(
                _capacity,
                'Capacity',
                keyboard: TextInputType.number,
                validate: (v) => (int.tryParse(v) ?? 0) > 0 ? null : 'Above 0',
              ),
            ),
          ],
        ),
        dropdown<String>(
          label: 'Status',
          value: _status,
          items: [for (final s in kRoomStatuses) (s, s)],
          onChanged: (v) => _status = v ?? _status,
        ),
      ],
      onSave: () => app.run(
        (db) => db.saveRoom(
          Room(
            id: widget.room?.id,
            number: _number.text.trim().toUpperCase(),
            building: _building,
            floor: _floor,
            capacity: int.parse(_capacity.text.trim()),
            type: _type,
            status: _status,
          ),
        ),
      ),
    );
  }
}
