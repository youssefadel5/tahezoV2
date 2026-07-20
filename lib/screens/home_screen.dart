import 'package:flutter/material.dart';
import '../models/item.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/category_style.dart';
import 'category_items_screen.dart';
import 'link_partner_screen.dart';

enum ItemFilter { all, remaining, bought }

class HomeScreen extends StatefulWidget {
  final String coupleId;
  final String myRole; // 'groom' or 'bride'

  const HomeScreen({super.key, required this.coupleId, required this.myRole});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _firestore = FirestoreService();
  final _searchCtrl = TextEditingController();
  String _query = '';
  ItemFilter _filter = ItemFilter.all;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchCtrl.addListener(() {
      setState(() => _query = _searchCtrl.text.trim());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _unlinkPartner() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('فك الارتباط بشريكك'),
        content: const Text(
          'هتفك الارتباط بشريكك، وهو هياخد قايمة جديدة يبدأ بيها من الأول. متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'فك الارتباط',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _firestore.unlinkPartner(
      coupleId: widget.coupleId,
      myRole: widget.myRole,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم فك الارتباط')));
  }

  Future<void> _syncMissingItems() async {
    setState(() => _syncing = true);
    final added = await _firestore.syncMissingDefaultItems(widget.coupleId);
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          added > 0
              ? 'تمام! اتضافت $added حاجة جديدة للقايمة 🎉'
              : 'القايمة عندك محدّثة بالفعل، مفيش حاجة جديدة',
        ),
      ),
    );
  }

  Widget _buildTab({
    required String role,
    required List<WeddingItem> items,
    required bool partnerLinked,
  }) {
    final isMyTab = role == widget.myRole;
    if (!isMyTab && !partnerLinked) {
      return _LockedPartnerTab(
        role: role,
        onLinkPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LinkPartnerScreen(
                coupleId: widget.coupleId,
                myRole: widget.myRole,
              ),
            ),
          );
        },
      );
    }
    return _CategoryList(
      items: items.where((i) => i.ownerRole == role).toList(),
      ownerRole: role,
      coupleId: widget.coupleId,
      myRole: widget.myRole,
      query: _query,
      filter: _filter,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            floating: true,
            expandedHeight: 190,
            actions: [
              IconButton(
                icon: _syncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.sync, color: Colors.white),
                onPressed: _syncing ? null : _syncMissingItems,
                tooltip: 'تحديث القايمة',
              ),
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: () => AuthService().signOut(),
                tooltip: 'خروج',
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (value) {
                  if (value == 'unlink') _unlinkPartner();
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'unlink',
                    child: Row(
                      children: [
                        Icon(Icons.link_off_rounded, color: Colors.red),
                        SizedBox(width: 8),
                        Text('فك الارتباط بشريكك'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(bottom: 56),
              title: const Text(
                'جهزها 💍',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Color(0xFF7C4DFF), Color(0xFFE91E63)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 70, 20, 0),
                    child: StreamBuilder<List<WeddingItem>>(
                      stream: _firestore.itemsStream(widget.coupleId),
                      builder: (context, snapshot) {
                        final items = snapshot.data ?? [];
                        return _OverallProgress(items: items);
                      },
                    ),
                  ),
                ),
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(122),
              child: Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      textAlign: TextAlign.right,
                      decoration: InputDecoration(
                        hintText: 'دور على حاجة أو قسم...',
                        prefixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => _searchCtrl.clear(),
                              ),
                        suffixIcon: const Icon(Icons.search),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _FilterChip(
                            label: 'الكل',
                            selected: _filter == ItemFilter.all,
                            onTap: () =>
                                setState(() => _filter = ItemFilter.all),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'متبقي',
                            selected: _filter == ItemFilter.remaining,
                            onTap: () =>
                                setState(() => _filter = ItemFilter.remaining),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'اتجاب ✓',
                            selected: _filter == ItemFilter.bought,
                            onTap: () =>
                                setState(() => _filter = ItemFilter.bought),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        body: Column(
          children: [
            Material(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).colorScheme.primary,
                unselectedLabelColor: Colors.grey,
                indicatorColor: Theme.of(context).colorScheme.primary,
                tabs: const [
                  Tab(icon: Icon(Icons.man_rounded), text: 'حاجات العريس'),
                  Tab(icon: Icon(Icons.woman_rounded), text: 'حاجات العروسة'),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<bool>(
                stream: _firestore.partnerLinkedStream(
                  widget.coupleId,
                  widget.myRole,
                ),
                builder: (context, linkedSnapshot) {
                  final partnerLinked = linkedSnapshot.data ?? false;
                  return StreamBuilder<List<WeddingItem>>(
                    stream: _firestore.itemsStream(widget.coupleId),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final items = snapshot.data!;
                      return TabBarView(
                        controller: _tabController,
                        children: [
                          _buildTab(
                            role: 'groom',
                            items: items,
                            partnerLinked: partnerLinked,
                          ),
                          _buildTab(
                            role: 'bride',
                            items: items,
                            partnerLinked: partnerLinked,
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverallProgress extends StatelessWidget {
  final List<WeddingItem> items;
  const _OverallProgress({required this.items});

  @override
  Widget build(BuildContext context) {
    final groom = items.where((i) => i.ownerRole == 'groom').toList();
    final bride = items.where((i) => i.ownerRole == 'bride').toList();
    final groomPct = groom.isEmpty
        ? 0.0
        : groom.where((i) => i.bought).length / groom.length;
    final bridePct = bride.isEmpty
        ? 0.0
        : bride.where((i) => i.bought).length / bride.length;

    return Row(
      children: [
        Expanded(
          child: _MiniProgress(
            label: 'العريس',
            value: groomPct,
            icon: Icons.man_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MiniProgress(
            label: 'العروسة',
            value: bridePct,
            icon: Icons.woman_rounded,
          ),
        ),
      ],
    );
  }
}

class _MiniProgress extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  const _MiniProgress({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.3),
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(value * 100).round()}%',
                  style: const TextStyle(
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
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? primary : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _LockedPartnerTab extends StatelessWidget {
  final String role; // 'groom' or 'bride'
  final VoidCallback onLinkPressed;

  const _LockedPartnerTab({required this.role, required this.onLinkPressed});

  @override
  Widget build(BuildContext context) {
    final label = role == 'groom' ? 'العريس' : 'العروسة';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_rounded,
                size: 40,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'قايمة $label لسه مقفولة',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'اربط حساب شريكك عشان تقدروا تشوفوا وتتابعوا قايمة بعض',
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onLinkPressed,
              icon: const Icon(Icons.link),
              label: const Text('اربط حساب شريكك'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  final List<WeddingItem> items;
  final String ownerRole;
  final String coupleId;
  final String myRole;
  final String query;
  final ItemFilter filter;

  const _CategoryList({
    required this.items,
    required this.ownerRole,
    required this.coupleId,
    required this.myRole,
    required this.query,
    required this.filter,
  });

  @override
  Widget build(BuildContext context) {
    final categories = <String, List<WeddingItem>>{};
    for (final item in items) {
      categories.putIfAbsent(item.category, () => []).add(item);
    }

    final normalizedQuery = query.trim();
    final entries = categories.entries.where((entry) {
      final categoryMatches =
          normalizedQuery.isEmpty ||
          entry.key.contains(normalizedQuery) ||
          entry.value.any((i) => i.name.contains(normalizedQuery));
      if (!categoryMatches) return false;

      switch (filter) {
        case ItemFilter.all:
          return true;
        case ItemFilter.remaining:
          return entry.value.any((i) => !i.bought);
        case ItemFilter.bought:
          return entry.value.any((i) => i.bought);
      }
    }).toList();

    if (entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 8),
            Text(
              'مفيش نتايج',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final categoryItems = entry.value;
        final boughtCount = categoryItems.where((i) => i.bought).length;
        final total = categoryItems.length;
        final progress = total == 0 ? 0.0 : boughtCount / total;
        final style = CategoryStyle.of(entry.key);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: style.color.withValues(alpha: 0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CategoryItemsScreen(
                      category: entry.key,
                      items: categoryItems,
                      coupleId: coupleId,
                      ownerRole: ownerRole,
                      myRole: myRole,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: style.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(style.icon, color: style.color, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.key,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: style.color.withValues(
                                alpha: 0.12,
                              ),
                              color: style.color,
                              minHeight: 7,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$boughtCount من $total اتجابوا',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (progress == 1.0)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.green,
                        size: 26,
                      )
                    else
                      Icon(
                        Icons.chevron_left_rounded,
                        color: Colors.grey.shade400,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
