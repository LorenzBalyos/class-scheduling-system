import 'package:flutter/material.dart';

import '../nav.dart';
import '../state.dart';
import 'common.dart';
import 'conflicts_page.dart';
import 'dashboard_page.dart';
import 'motion.dart';
import 'reports_page.dart';
import 'rooms_page.dart';
import 'schedules_page.dart';
import 'sections_page.dart';
import 'subjects_page.dart';
import 'teachers_page.dart';

/// Floating sidebar on wide screens, drawer on narrow ones.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  AppPage _page = AppPage.dashboard;

  @override
  void initState() {
    super.initState();
    app.pageRequest.addListener(_onRequest);
  }

  @override
  void dispose() {
    app.pageRequest.removeListener(_onRequest);
    super.dispose();
  }

  /// Another page (e.g. a dashboard quick action) asked to switch page.
  void _onRequest() {
    final p = app.pageRequest.value;
    if (p != null) _go(p);
  }

  void _go(AppPage p) => setState(() => _page = p);

  Widget _body() => switch (_page) {
    AppPage.dashboard => const DashboardPage(),
    AppPage.schedules => const SchedulesPage(),
    AppPage.conflicts => const ConflictsPage(),
    AppPage.reports => const ReportsPage(),
    AppPage.subjects => const SubjectsPage(),
    AppPage.teachers => const TeachersPage(),
    AppPage.rooms => const RoomsPage(),
    AppPage.sections => const SectionsPage(),
  };

  Future<void> _dataMenu(String action) async {
    final sample = action == 'sample';
    final ok = await confirmDialog(
      context,
      title: sample ? 'Load sample data?' : 'Clear all data?',
      message: sample
          ? 'This replaces every record with the sample school (it includes 3 '
                'deliberate conflicts for demonstration).'
          : 'This deletes every subject, teacher, room, section and schedule.',
      confirmLabel: sample ? 'Load sample data' : 'Clear everything',
      danger: !sample,
    );
    if (!ok) return;
    await app.run((db) => sample ? db.loadSampleData() : db.clearAll());
    if (mounted) {
      showSnack(context, sample ? 'Sample data loaded.' : 'All data cleared.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    // New pages grow out of a circle in the top-left corner.
    final content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 650),
      transitionBuilder: circleRevealTransition,
      layoutBuilder: (current, previous) =>
          Stack(children: [...previous, ?current]),
      child: KeyedSubtree(key: ValueKey(_page), child: _body()),
    );
    return BubbleBackground(
      child: wide
          ? Scaffold(
              backgroundColor: Colors.transparent,
              body: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _Sidebar(
                      page: _page,
                      onSelect: _go,
                      onDataMenu: _dataMenu,
                    ),
                  ),
                  Expanded(child: content),
                ],
              ),
            )
          : Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: AppColors.charcoal,
                foregroundColor: AppColors.ink,
                titleSpacing: 0,
                title: const Row(
                  children: [
                    PulseRings(size: 30),
                    SizedBox(width: 10),
                    Text(
                      'Class Scheduler',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              drawer: Drawer(
                backgroundColor: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _Sidebar(
                    page: _page,
                    onSelect: (p) {
                      Navigator.pop(context);
                      _go(p);
                    },
                    onDataMenu: _dataMenu,
                  ),
                ),
              ),
              body: content,
            ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.page,
    required this.onSelect,
    required this.onDataMenu,
  });
  final AppPage page;
  final ValueChanged<AppPage> onSelect;
  final ValueChanged<String> onDataMenu;

  static const _itemH = 50.0;
  static const _gap = 6.0;
  static const _groupGap = 40.0;

  /// Vertical position of a nav item (the "Manage" group has a heading).
  static double _top(AppPage p) =>
      p.index * (_itemH + _gap) +
      (p.index >= AppPage.rooms.index ? _groupGap : 0);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 236,
      decoration: BoxDecoration(
        color: const Color(0xFF242328),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 30,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 16, 22),
              child: Row(
                children: [
                  PulseRings(size: 46),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: 'Class\n',
                        style: TextStyle(color: AppColors.ink),
                        children: [
                          TextSpan(
                            text: 'Scheduler',
                            style: TextStyle(color: AppColors.coral),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        height: 1.05,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: ListenableBuilder(
                  listenable: app,
                  builder: (context, _) => SizedBox(
                    height: _top(AppPage.values.last) + _itemH,
                    child: Stack(
                      children: [
                        // The gradient pill glides to the selected item.
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 480),
                          curve: Curves.easeOutBack,
                          top: _top(page),
                          left: 0,
                          right: 0,
                          height: _itemH,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: AppColors.gradient,
                              borderRadius: BorderRadius.circular(_itemH / 2),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.coral.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: _top(AppPage.rooms) - _groupGap + 12,
                          left: 16,
                          child: const Text(
                            'MANAGE',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        for (final p in AppPage.values)
                          Positioned(
                            top: _top(p),
                            left: 0,
                            right: 0,
                            height: _itemH,
                            child: _NavItem(
                              page: p,
                              selected: p == page,
                              badge: p == AppPage.conflicts
                                  ? app.conflicts.length
                                  : 0,
                              onTap: () => onSelect(p),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
              child: PopupMenuButton<String>(
                tooltip: 'Data options',
                onSelected: onDataMenu,
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'sample',
                    child: Text('Load sample data'),
                  ),
                  PopupMenuItem(value: 'clear', child: Text('Clear all data')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.storage_rounded,
                        color: AppColors.blush,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Data',
                          style: TextStyle(color: AppColors.ink),
                        ),
                      ),
                      Icon(Icons.more_horiz_rounded, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.page,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });
  final AppPage page;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    final fg = sel
        ? AppColors.charcoal
        : (_hover ? AppColors.ink : AppColors.silver);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        key: Key('nav_${widget.page.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: !sel && _hover
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            children: [
              // The icon does a little hop when selected.
              AnimatedSlide(
                offset: sel ? const Offset(0, -0.08) : Offset.zero,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: AnimatedScale(
                  scale: sel ? 1.18 : (_hover ? 1.08 : 1),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  child: Icon(widget.page.icon, color: fg, size: 21),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 250),
                  style: TextStyle(
                    color: fg,
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                  ),
                  child: Text(widget.page.label),
                ),
              ),
              if (widget.badge > 0)
                Heartbeat(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.charcoal : AppColors.danger,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${widget.badge}',
                      style: TextStyle(
                        color: sel ? AppColors.coral : AppColors.charcoal,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
