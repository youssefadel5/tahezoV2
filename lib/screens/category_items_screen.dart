import 'package:flutter/material.dart';
import '../models/item.dart';
import '../services/firestore_service.dart';
import '../services/onesignal_notify_service.dart';
import '../utils/category_style.dart';

enum _LocalFilter { all, remaining, bought }

class CategoryItemsScreen extends StatefulWidget {
  final String category;
  final List<WeddingItem> items; // نسخة أولية، هيتم تحديثها لحظيًا
  final String coupleId;
  final String ownerRole; // صاحب القسم ده: 'groom' أو 'bride'
  final String myRole; // دوري أنا

  const CategoryItemsScreen({
    super.key,
    required this.category,
    required this.items,
    required this.coupleId,
    required this.ownerRole,
    required this.myRole,
  });

  @override
  State<CategoryItemsScreen> createState() => _CategoryItemsScreenState();
}

class _CategoryItemsScreenState extends State<CategoryItemsScreen> {
  final _firestore = FirestoreService();
  final _notify = OneSignalNotifyService();
  final _newItemCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  String _query = '';
  _LocalFilter _filter = _LocalFilter.all;

  bool get _isMine => widget.ownerRole == widget.myRole;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _query = _searchCtrl.text.trim());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _newItemCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggle(WeddingItem item) async {
    final byName = widget.myRole == 'groom' ? 'العريس' : 'العروسة';
    final newBought = !item.bought;
    try {
      await _firestore.toggleBought(
        widget.coupleId,
        item.id,
        newBought,
        byName,
      );

      // لو اتعلّم إنها "اتجابت"، نبعت إشعار للشريك
      if (newBought) {
        final partnerPlayerId = await _firestore.getPartnerPlayerId(
          widget.coupleId,
          widget.myRole,
        );
        if (partnerPlayerId != null) {
          await _notify.sendToPlayer(
            playerId: partnerPlayerId,
            title: 'حاجة جديدة اتجابت 🎉',
            body: '$byName جاب "${item.name}" من قسم ${widget.category}',
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حصل خطأ: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  Future<void> _addItem() async {
    final name = _newItemCtrl.text.trim();
    if (name.isEmpty) return;
    try {
      await _firestore.addCustomItem(
        widget.coupleId,
        name,
        widget.category,
        widget.ownerRole,
      );
      _newItemCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حصل خطأ: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  Future<void> _delete(WeddingItem item) async {
    try {
      await _firestore.deleteItem(widget.coupleId, item.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حصل خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyle.of(widget.category);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FB),
      appBar: AppBar(
        title: Text(widget.category),
        backgroundColor: style.color,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<WeddingItem>>(
        stream: _firestore.itemsStream(widget.coupleId),
        initialData: widget.items,
        builder: (context, snapshot) {
          final allItems = (snapshot.data ?? widget.items)
              .where(
                (i) =>
                    i.category == widget.category &&
                    i.ownerRole == widget.ownerRole,
              )
              .toList();

          final boughtCount = allItems.where((i) => i.bought).length;
          final total = allItems.length;
          final progress = total == 0 ? 0.0 : boughtCount / total;

          final items = allItems.where((i) {
            final matchesQuery = _query.isEmpty || i.name.contains(_query);
            if (!matchesQuery) return false;
            switch (_filter) {
              case _LocalFilter.all:
                return true;
              case _LocalFilter.remaining:
                return !i.bought;
              case _LocalFilter.bought:
                return i.bought;
            }
          }).toList();

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: style.color,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.3,
                              ),
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$boughtCount / $total',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchCtrl,
                      textAlign: TextAlign.right,
                      decoration: InputDecoration(
                        hintText: 'دور في القسم ده...',
                        filled: true,
                        fillColor: Colors.white,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: const Icon(Icons.search),
                        prefixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => _searchCtrl.clear(),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _Chip(
                          label: 'الكل',
                          color: style.color,
                          selected: _filter == _LocalFilter.all,
                          onTap: () =>
                              setState(() => _filter = _LocalFilter.all),
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: 'متبقي',
                          color: style.color,
                          selected: _filter == _LocalFilter.remaining,
                          onTap: () =>
                              setState(() => _filter = _LocalFilter.remaining),
                        ),
                        const SizedBox(width: 8),
                        _Chip(
                          label: 'اتجاب ✓',
                          color: style.color,
                          selected: _filter == _LocalFilter.bought,
                          onTap: () =>
                              setState(() => _filter = _LocalFilter.bought),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'مفيش نتايج',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Dismissible(
                              key: ValueKey(item.id),
                              direction: _isMine
                                  ? DismissDirection.endToStart
                                  : DismissDirection.none,
                              background: Container(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade400,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.delete_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              confirmDismiss: (_) async {
                                return await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('تأكيد الحذف'),
                                        content: Text(
                                          'تمسح "${item.name}" من القايمة؟',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: const Text('إلغاء'),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: const Text(
                                              'مسح',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ) ??
                                    false;
                              },
                              onDismissed: (_) => _delete(item),
                              child: CheckboxListTile(
                                value: item.bought,
                                onChanged: _isMine
                                    ? (_) => _toggle(item)
                                    : null,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                activeColor: style.color,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                title: Text(
                                  item.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    decoration: item.bought
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: item.bought
                                        ? Colors.grey
                                        : Colors.black87,
                                  ),
                                ),
                                subtitle:
                                    item.bought && item.boughtByName != null
                                    ? Text(
                                        'اتجابت بواسطة ${item.boughtByName}',
                                        style: TextStyle(
                                          color: style.color,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_isMine)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newItemCtrl,
                          textAlign: TextAlign.right,
                          decoration: InputDecoration(
                            hintText: 'ضيف حاجة جديدة للقسم ده',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            isDense: true,
                          ),
                          onSubmitted: (_) => _addItem(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _addItem,
                        icon: const Icon(Icons.add),
                        style: IconButton.styleFrom(
                          backgroundColor: style.color,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'ده قسم شريكك، إنت بس تقدر تشوف',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
