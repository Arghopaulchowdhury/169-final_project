// lib/pages/order_history_page.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase, SupabaseClient;

/// Order History page
/// - Search by order ID or item name
/// - Filter by status
/// - Optional date range filter
/// - Pull-to-refresh (mock) + randomize totals for demo
/// - Optional Supabase sync (best-effort; safe to ignore if table not present)
///
/// Suggested Supabase schema (optional):
/// create table if not exists public.orders (
///   id text primary key,
///   user_id uuid references auth.users(id) on delete cascade,
///   status text check (status in ('pending','paid','shipped','delivered','cancelled')),
///   placed_at timestamptz not null default now(),
///   items jsonb not null default '[]'::jsonb,  -- [{name, qty, price}]
///   total numeric not null default 0
/// );
class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

enum OrderStatus { pending, paid, shipped, delivered, cancelled }

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  // -------- Config --------
  static const String currencySymbol = '৳'; // change if needed
  static const bool enableSupabaseSync = true;

  SupabaseClient get _sb => Supabase.instance.client;

  // -------- State --------
  final TextEditingController _search = TextEditingController();
  bool _loading = false;
  DateTimeRange? _range;
  final Set<OrderStatus> _selectedStatuses = {OrderStatus.paid, OrderStatus.shipped, OrderStatus.delivered};

  List<OrderModel> _orders = [
    OrderModel.sample('CP-240001', DateTime.now().subtract(const Duration(days: 1)), OrderStatus.delivered, [
      OrderItem('Manipuri Shawl', 1, 1290),
      OrderItem('Handloom Saree', 1, 3490),
    ]),
    OrderModel.sample('CP-240002', DateTime.now().subtract(const Duration(days: 3)), OrderStatus.shipped, [
      OrderItem('Copper Bangle', 2, 450),
      OrderItem('Clay Pot', 1, 890),
    ]),
    OrderModel.sample('CP-240003', DateTime.now().subtract(const Duration(days: 6)), OrderStatus.paid, [
      OrderItem('Herbal Oil', 2, 390),
    ]),
    OrderModel.sample('CP-240004', DateTime.now().subtract(const Duration(days: 9)), OrderStatus.cancelled, [
      OrderItem('Tea Pack', 3, 220),
    ]),
    OrderModel.sample('CP-240005', DateTime.now().subtract(const Duration(days: 15)), OrderStatus.pending, [
      OrderItem('Handmade Notebook', 2, 250),
      OrderItem('Bamboo Basket', 1, 780),
    ]),
  ];

  @override
  void initState() {
    super.initState();
    _maybeLoadFromSupabase();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // -------- Supabase sync (optional) --------
  Future<void> _maybeLoadFromSupabase() async {
    if (!enableSupabaseSync) return;
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      setState(() => _loading = true);

      final rows = await _sb
          .from('orders')
          .select()
          .eq('user_id', user.id)
          .order('placed_at', ascending: false);

      final result = <OrderModel>[];
      for (final r in rows) {
        result.add(OrderModel.fromRow(r));
      }

      setState(() => _orders = result);
    } catch (_) {
      // ignore if table missing/permissions; keep local demo list
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // -------- UI helpers --------
  List<OrderModel> get _filtered {
    final q = _search.text.trim().toLowerCase();
    final now = DateTime.now();
    return _orders.where((o) {
      // status filter
      if (_selectedStatuses.isNotEmpty && !_selectedStatuses.contains(o.status)) return false;

      // date range filter
      if (_range != null) {
        final start = DateTime(_range!.start.year, _range!.start.month, _range!.start.day);
        final end = DateTime(_range!.end.year, _range!.end.month, _range!.end.day, 23, 59, 59);
        if (o.placedAt.isBefore(start) || o.placedAt.isAfter(end)) return false;
      } else {
        // default: last 30 days window (soft)
        if (o.placedAt.isBefore(now.subtract(const Duration(days: 30)))) return false;
      }

      // search by id or item
      if (q.isNotEmpty) {
        final inId = o.id.toLowerCase().contains(q);
        final inItems = o.items.any((it) => it.name.toLowerCase().contains(q));
        if (!(inId || inItems)) return false;
      }
      return true;
    }).toList();
  }

  double get _sumFiltered => _filtered.fold(0.0, (p, e) => p + e.total);

  String _fmtCurrency(num v) => '$currencySymbol${v.toStringAsFixed(2)}';

  Color _statusColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.paid:
        return Colors.blue;
      case OrderStatus.shipped:
        return Colors.purple;
      case OrderStatus.delivered:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }

  String _statusText(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.paid:
        return 'Paid';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 450));
    final rnd = Random();
    setState(() {
      // slightly randomize totals to simulate live updates
      _orders = _orders
          .map((o) {
            final factor = 1 + (rnd.nextDouble() * 0.04 - 0.02); // ±2%
            return o.copyWith(totalOverride: (o.total * factor).clamp(0, 1e9).toDouble());
          })
          .toList();
      _loading = false;
    });
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _range ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 14)),
            end: now,
          ),
    );
    if (picked != null) setState(() => _range = picked);
  }

  void _clearDateRange() => setState(() => _range = null);

  void _toggleStatus(OrderStatus s) {
    setState(() {
      if (_selectedStatuses.contains(s)) {
        _selectedStatuses.remove(s);
      } else {
        _selectedStatuses.add(s);
      }
    });
  }

  void _showDetails(OrderModel o) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('Order ${o.id}'),
              subtitle: Text(
                '${o.placedAt.toLocal()}',
                style: TextStyle(color: Colors.grey[700]),
              ),
              trailing: Chip(
                label: Text(_statusText(o.status)),
                backgroundColor: _statusColor(o.status).withOpacity(.12),
                labelStyle: TextStyle(
                  color: _statusColor(o.status),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 4),
            ...o.items.map(
              (it) => ListTile(
                dense: true,
                title: Text(it.name),
                subtitle: Text('x${it.qty} × ${_fmtCurrency(it.price)}'),
                trailing: Text(_fmtCurrency(it.qty * it.price),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const Divider(),
            ListTile(
              dense: true,
              title: const Text('Total', style: TextStyle(fontWeight: FontWeight.w700)),
              trailing: Text(_fmtCurrency(o.total),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // -------- Build --------
  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: _range == null ? 'Filter by date range' : 'Clear date range',
            onPressed: _range == null ? _pickDateRange : _clearDateRange,
            icon: Icon(_range == null ? Icons.date_range : Icons.clear),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search order id or item…',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          // Status filter chips
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              children: [
                const SizedBox(width: 4),
                _statusChip(OrderStatus.pending),
                _statusChip(OrderStatus.paid),
                _statusChip(OrderStatus.shipped),
                _statusChip(OrderStatus.delivered),
                _statusChip(OrderStatus.cancelled),
                const SizedBox(width: 4),
              ],
            ),
          ),

          // Summary bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Orders: ${filtered.length}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Text(
                  'Sum: ${_fmtCurrency(_sumFiltered)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),

          // List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final o = filtered[i];
                  return Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: _orderAvatar(o),
                      title: Text('Order ${o.id}'),
                      subtitle: Text(
                        '${o.items.length} item${o.items.length == 1 ? '' : 's'} · ${o.placedAt.toLocal()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _fmtCurrency(o.total),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Chip(
                            padding: EdgeInsets.zero,
                            labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                            label: Text(_statusText(o.status)),
                            backgroundColor: _statusColor(o.status).withOpacity(.12),
                            labelStyle: TextStyle(
                              color: _statusColor(o.status),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      onTap: () => _showDetails(o),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
    ));
  }

  Widget _orderAvatar(OrderModel o) {
    final bg = _statusColor(o.status).withOpacity(.12);
    final fg = _statusColor(o.status);
    final text = o.id.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final init = text.isNotEmpty ? text.substring(0, text.length >= 2 ? 2 : 1) : 'ID';
    return CircleAvatar(
      backgroundColor: bg,
      child: Text(init, style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
    );
  }

  Widget _statusChip(OrderStatus s) {
    final selected = _selectedStatuses.contains(s);
    final color = _statusColor(s);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        selected: selected,
        label: Text(_statusText(s)),
        onSelected: (_) => _toggleStatus(s),
        selectedColor: color.withOpacity(.16),
        labelStyle: TextStyle(
          color: selected ? color : Colors.black87,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        side: BorderSide(color: selected ? color : Colors.grey.shade300),
      ),
    );
  }
}

// -------- Models --------
class OrderModel {
  final String id;
  final DateTime placedAt;
  final OrderStatus status;
  final List<OrderItem> items;
  final double? _totalOverride;

  OrderModel(this.id, this.placedAt, this.status, this.items, {double? totalOverride})
      : _totalOverride = totalOverride;

  double get total => _totalOverride ?? items.fold(0.0, (p, e) => p + e.price * e.qty);

  OrderModel copyWith({
    String? id,
    DateTime? placedAt,
    OrderStatus? status,
    List<OrderItem>? items,
    double? totalOverride,
  }) {
    return OrderModel(
      id ?? this.id,
      placedAt ?? this.placedAt,
      status ?? this.status,
      items ?? this.items,
      totalOverride: totalOverride ?? _totalOverride,
    );
  }

  factory OrderModel.sample(String id, DateTime when, OrderStatus status, List<OrderItem> items) {
    return OrderModel(id, when, status, items);
  }

  // Supabase row -> model
  static OrderModel fromRow(Map<String, dynamic> r) {
    final statusStr = (r['status'] as String? ?? 'pending').toLowerCase();
    final st = switch (statusStr) {
      'paid' => OrderStatus.paid,
      'shipped' => OrderStatus.shipped,
      'delivered' => OrderStatus.delivered,
      'cancelled' => OrderStatus.cancelled,
      _ => OrderStatus.pending,
    };
    final itemsJson = (r['items'] as List?) ?? const [];
    final items = itemsJson
        .map((e) => OrderItem(
              (e['name'] as String?) ?? 'Item',
              (e['qty'] as num?)?.toInt() ?? 1,
              (e['price'] as num?)?.toDouble() ?? 0.0,
            ))
        .toList();
    return OrderModel(
      (r['id'] as String?) ?? 'Order',
      DateTime.tryParse((r['placed_at'] as String?) ?? '') ?? DateTime.now(),
      st,
      items,
      totalOverride: (r['total'] as num?)?.toDouble(),
    );
  }
}

class OrderItem {
  final String name;
  final int qty;
  final double price;
  const OrderItem(this.name, this.qty, this.price);
}
