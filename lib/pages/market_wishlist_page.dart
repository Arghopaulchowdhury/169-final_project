// lib/pages/market_wishlist_page.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase, SupabaseClient;

/// A simple "Shares Price List & Wishlist" page with two tabs:
/// - Shares: browse, search, sort, and add/remove items to wishlist
/// - Wishlist: view/remove saved items
///
/// Works offline with in-memory state by default.
/// Optional Supabase sync is provided (best-effort; safe to ignore if table not present).
///
/// 🗄️ Suggested Supabase table (optional):
/// create table if not exists public.wishlist (
///   user_id uuid references auth.users(id) on delete cascade,
///   ticker text not null,
///   created_at timestamptz default now(),
///   primary key (user_id, ticker)
/// );
class MarketWishlistPage extends StatefulWidget {
  const MarketWishlistPage({super.key});

  @override
  State<MarketWishlistPage> createState() => _MarketWishlistPageState();
}

class _MarketWishlistPageState extends State<MarketWishlistPage>
    with SingleTickerProviderStateMixin {
  // --------- Config ---------
  static const String currencySymbol = '৳'; // Change to '$' if you prefer
  static const bool enableSupabaseSync = true; // set false to disable remote sync

  // Supabase client (available once Supabase.initialize() is called in main.dart)
  SupabaseClient get _sb => Supabase.instance.client;

  final TextEditingController _search = TextEditingController();
  SortBy _sortBy = SortBy.ticker;
  bool _desc = false;
  bool _loading = false;

  // In-memory master list (mock prices); you can swap this with live data later.
  List<ShareItem> _shares = <ShareItem>[
    ShareItem('AAPL', 'Apple Inc.', 196.12, 0.84),
    ShareItem('GOOGL', 'Alphabet Inc.', 158.25, 1.12),
    ShareItem('MSFT', 'Microsoft Corp.', 418.70, 0.42),
    ShareItem('META', 'Meta Platforms', 502.31, 1.90),
    ShareItem('TSLA', 'Tesla Inc.', 244.88, 2.55),
    ShareItem('NVDA', 'NVIDIA Corp.', 119.42, 3.12),
    ShareItem('AMZN', 'Amazon.com Inc.', 181.66, 0.22),
    ShareItem('NFLX', 'Netflix Inc.', 639.12, 0.74),
    ShareItem('BABA', 'Alibaba Group', 79.44, 0.18),
    ShareItem('ORCL', 'Oracle Corp.', 137.10, 0.21),
  ];

  // Wishlist is tracked by ticker symbol
  final Set<String> _wishlist = <String>{};

  @override
  void initState() {
    super.initState();
    _maybeLoadWishlistFromSupabase();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // ---------- Supabase Sync (Optional) ----------
  Future<void> _maybeLoadWishlistFromSupabase() async {
    if (!enableSupabaseSync) return;
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      setState(() => _loading = true);
      final res = await _sb
          .from('wishlist')
          .select('ticker')
          .eq('user_id', user.id)
          .order('created_at');
      final tickers = <String>{};
      for (final row in res) {
        final t = (row['ticker'] as String?)?.toUpperCase().trim();
        if (t != null && t.isNotEmpty) tickers.add(t);
      }
      setState(() => _wishlist
        ..clear()
        ..addAll(tickers));
    } catch (_) {
      // Silently ignore if table not found / no permission etc.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleWishlistRemote(String ticker, bool add) async {
    if (!enableSupabaseSync) return;
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      if (add) {
        await _sb.from('wishlist').upsert({
          'user_id': user.id,
          'ticker': ticker,
        });
      } else {
        await _sb
            .from('wishlist')
            .delete()
            .eq('user_id', user.id)
            .eq('ticker', ticker);
      }
    } catch (_) {
      // Ignore remote failures to keep UX smooth
    }
  }

  // ---------- UI Helpers ----------
  List<ShareItem> get _filteredSorted {
    final q = _search.text.trim().toLowerCase();
    final filtered = _shares.where((s) {
      if (q.isEmpty) return true;
      return s.ticker.toLowerCase().contains(q) ||
          s.name.toLowerCase().contains(q);
    }).toList();

    filtered.sort((a, b) {
      int cmp;
      switch (_sortBy) {
        case SortBy.ticker:
          cmp = a.ticker.compareTo(b.ticker);
          break;
        case SortBy.name:
          cmp = a.name.compareTo(b.name);
          break;
        case SortBy.price:
          cmp = a.price.compareTo(b.price);
          break;
        case SortBy.change:
          cmp = a.change.compareTo(b.change);
          break;
      }
      return _desc ? -cmp : cmp;
    });

    return filtered;
  }

  Future<void> _randomRefresh() async {
    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 400));
    final rnd = Random();
    setState(() {
      _shares = _shares
          .map((e) {
            final d = (rnd.nextDouble() * 2 - 1); // [-1, +1]
            final newPrice = (e.price * (1 + d / 100)).clamp(0.01, 999999.0);
            final newChange = (d * 1.5);
            return e.copyWith(price: newPrice, change: newChange);
          })
          .toList()
          .cast<ShareItem>();
      _loading = false;
    });
  }

  void _toggleWishlist(String ticker) {
    final t = ticker.toUpperCase();
    final willAdd = !_wishlist.contains(t);
    setState(() {
      if (willAdd) {
        _wishlist.add(t);
      } else {
        _wishlist.remove(t);
      }
    });
    _toggleWishlistRemote(t, willAdd);
  }

  void _clearWishlist() {
    final items = _wishlist.toList(growable: false);
    setState(() => _wishlist.clear());
    for (final t in items) {
      _toggleWishlistRemote(t, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = const [
      Tab(icon: Icon(Icons.trending_up), text: 'Shares'),
      Tab(icon: Icon(Icons.favorite_border), text: 'Wishlist'),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Market & Wishlist'),
          bottom: TabBar(tabs: tabs),
          actions: [
            IconButton(
              tooltip: 'Refresh prices',
              onPressed: _loading ? null : _randomRefresh,
              icon: const Icon(Icons.refresh),
            ),
            PopupMenuButton<_SortCommand>(
              tooltip: 'Sort',
              onSelected: (cmd) {
                setState(() {
                  _sortBy = cmd.by;
                  _desc = cmd.desc;
                });
              },
              itemBuilder: (ctx) => [
                _sortItem('Ticker (A→Z)', SortBy.ticker, false),
                _sortItem('Ticker (Z→A)', SortBy.ticker, true),
                _sortItem('Name (A→Z)', SortBy.name, false),
                _sortItem('Name (Z→A)', SortBy.name, true),
                _sortItem('Price (Low→High)', SortBy.price, false),
                _sortItem('Price (High→Low)', SortBy.price, true),
                _sortItem('Change (Low→High)', SortBy.change, false),
                _sortItem('Change (High→Low)', SortBy.change, true),
              ],
              icon: const Icon(Icons.sort),
            ),
          ],
        ),
        body: TabBarView(
          children: [
            // --------- Shares tab ---------
            RefreshIndicator(
              onRefresh: _randomRefresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search ticker or name…',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loading)
                    const LinearProgressIndicator(minHeight: 2),
                  const SizedBox(height: 8),
                  ..._filteredSorted.map((s) => _ShareCard(
                        item: s,
                        currencySymbol: currencySymbol,
                        inWishlist: _wishlist.contains(s.ticker),
                        onToggleWishlist: () => _toggleWishlist(s.ticker),
                      )),
                  const SizedBox(height: 24),
                ],
              ),
            ),

            // --------- Wishlist tab ---------
            Column(
              children: [
                if (_wishlist.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Text('Your wishlist is empty.'),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _wishlist.length,
                      itemBuilder: (ctx, i) {
                        final t = _wishlist.elementAt(i);
                        final s = _shares.firstWhere(
                          (e) => e.ticker == t,
                          orElse: () => ShareItem(t, 'Custom', 0.0, 0.0),
                        );
                        return _ShareCard(
                          item: s,
                          currencySymbol: currencySymbol,
                          inWishlist: true,
                          onToggleWishlist: () => _toggleWishlist(t),
                        );
                      },
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Items: ${_wishlist.length}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _wishlist.isEmpty ? null : _clearWishlist,
                        icon: const Icon(Icons.delete_sweep),
                        label: const Text('Clear'),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<_SortCommand> _sortItem(
      String text, SortBy by, bool desc) {
    final selected = (_sortBy == by && _desc == desc);
    return PopupMenuItem<_SortCommand>(
      value: _SortCommand(by, desc),
      child: Row(
        children: [
          if (selected) const Icon(Icons.check, size: 18),
          if (selected) const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }
}

// --------- Widgets / Models ---------
class _ShareCard extends StatelessWidget {
  const _ShareCard({
    required this.item,
    required this.currencySymbol,
    required this.inWishlist,
    required this.onToggleWishlist,
  });

  final ShareItem item;
  final String currencySymbol;
  final bool inWishlist;
  final VoidCallback onToggleWishlist;

  @override
  Widget build(BuildContext context) {
    final changeColor =
        item.change == 0 ? Colors.grey : (item.change > 0 ? Colors.green : Colors.red);
    final changePrefix = item.change > 0 ? '+' : '';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          child: Text(_initials(item.ticker)),
        ),
        title: Text('${item.ticker} · ${item.name}',
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '$currencySymbol${item.price.toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$changePrefix${item.change.toStringAsFixed(2)}%',
              style: TextStyle(
                color: changeColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            IconButton(
              tooltip: inWishlist ? 'Remove from wishlist' : 'Add to wishlist',
              onPressed: onToggleWishlist,
              icon: Icon(
                inWishlist ? Icons.favorite : Icons.favorite_border,
              ),
            ),
          ],
        ),
        onTap: () => _showDetails(context, item, currencySymbol, inWishlist, onToggleWishlist),
      ),
    );
  }

  String _initials(String ticker) {
    final t = ticker.trim().toUpperCase();
    if (t.length <= 2) return t;
    return t.substring(0, 2);
  }

  void _showDetails(BuildContext context, ShareItem s, String currencySymbol,
      bool inWishlist, VoidCallback onToggleWishlist) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CircleAvatar(child: Text(_initials(s.ticker))),
              title: Text('${s.ticker} · ${s.name}'),
              subtitle: Text('$currencySymbol${s.price.toStringAsFixed(2)}'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onToggleWishlist,
                    icon: Icon(inWishlist ? Icons.favorite : Icons.favorite_border),
                    label: Text(inWishlist ? 'Remove from wishlist' : 'Add to wishlist'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class ShareItem {
  final String ticker;
  final String name;
  final double price; // current price
  final double change; // percent change

  const ShareItem(this.ticker, this.name, this.price, this.change);

  ShareItem copyWith({String? ticker, String? name, double? price, double? change}) {
    return ShareItem(
      ticker ?? this.ticker,
      name ?? this.name,
      price ?? this.price,
      change ?? this.change,
    );
    }
}

enum SortBy { ticker, name, price, change }

class _SortCommand {
  final SortBy by;
  final bool desc;
  const _SortCommand(this.by, this.desc);
}
