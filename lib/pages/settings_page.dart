// lib/pages/settings_page.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// App Settings page:
/// - Theme preference (System / Light / Dark)
/// - Language (English / Bangla)
/// - Currency (৳ BDT / ₹ INR / $ USD)
/// - Notifications (on/off)
/// Persists preferences to Supabase Auth user metadata (requires signed-in user).
///
/// Saved metadata keys:
///   pref_theme:        'system' | 'light' | 'dark'
///   pref_language:     'en' | 'bn'
///   pref_currency:     'BDT' | 'INR' | 'USD'
///   pref_notifications: true | false
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

enum ThemePref { system, light, dark }
enum LanguagePref { en, bn }
enum CurrencyPref { BDT, INR, USD }

class _SettingsPageState extends State<SettingsPage> {
  // Current selections (defaults)
  ThemePref _theme = ThemePref.system;
  LanguagePref _lang = LanguagePref.en;
  CurrencyPref _currency = CurrencyPref.BDT;
  bool _notifications = true;

  bool _loading = false;
  bool _saving = false;

  SupabaseClient get _sb => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadFromUserMetadata();
  }

  Future<void> _loadFromUserMetadata() async {
    setState(() => _loading = true);
    try {
      final user = _sb.auth.currentUser;
      if (user != null) {
        final data = user.userMetadata ?? {};
        _theme = _parseTheme(data['pref_theme'] as String?);
        _lang = _parseLang(data['pref_language'] as String?);
        _currency = _parseCurrency(data['pref_currency'] as String?);
        final notif = data['pref_notifications'];
        _notifications = (notif is bool) ? notif : true;
      }
    } catch (_) {
      // ignore, keep defaults
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final user = _sb.auth.currentUser;
    if (user == null) {
      _snack('Please sign in to save settings.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _sb.auth.updateUser(
        UserAttributes(
          data: {
            'pref_theme': _themeName(_theme),
            'pref_language': _langName(_lang),
            'pref_currency': _currencyName(_currency),
            'pref_notifications': _notifications,
          },
        ),
      );
      _snack('Settings saved');
    } catch (e) {
      _snack('Failed to save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _resetDefaults() {
    setState(() {
      _theme = ThemePref.system;
      _lang = LanguagePref.en;
      _currency = CurrencyPref.BDT;
      _notifications = true;
    });
  }

  // ---------- Helpers ----------
  String _currencySymbol(CurrencyPref c) {
    switch (c) {
      case CurrencyPref.BDT:
        return '৳';
      case CurrencyPref.INR:
        return '₹';
      case CurrencyPref.USD:
        return '\$';
    }
  }

  String _themeName(ThemePref t) {
    switch (t) {
      case ThemePref.system:
        return 'system';
      case ThemePref.light:
        return 'light';
      case ThemePref.dark:
        return 'dark';
    }
  }

  ThemePref _parseTheme(String? s) {
    switch (s) {
      case 'light':
        return ThemePref.light;
      case 'dark':
        return ThemePref.dark;
      case 'system':
      default:
        return ThemePref.system;
    }
  }

  String _langName(LanguagePref l) {
    switch (l) {
      case LanguagePref.en:
        return 'en';
      case LanguagePref.bn:
        return 'bn';
    }
  }

  LanguagePref _parseLang(String? s) {
    switch (s) {
      case 'bn':
        return LanguagePref.bn;
      case 'en':
      default:
        return LanguagePref.en;
    }
  }

  String _currencyName(CurrencyPref c) {
    switch (c) {
      case CurrencyPref.BDT:
        return 'BDT';
      case CurrencyPref.INR:
        return 'INR';
      case CurrencyPref.USD:
        return 'USD';
    }
  }

  CurrencyPref _parseCurrency(String? s) {
    switch (s) {
      case 'INR':
        return CurrencyPref.INR;
      case 'USD':
        return CurrencyPref.USD;
      case 'BDT':
      default:
        return CurrencyPref.BDT;
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    final symbol = _currencySymbol(_currency);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings & Preferences'),
        actions: [
          IconButton(
            tooltip: 'Reset to defaults',
            onPressed: _saving ? null : _resetDefaults,
            icon: const Icon(Icons.restore),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // --- Theme ---
                _SectionCard(
                  title: 'Theme',
                  subtitle: 'Choose how the app looks',
                  child: DropdownButtonFormField<ThemePref>(
                    value: _theme,
                    items: const [
                      DropdownMenuItem(value: ThemePref.system, child: Text('System default')),
                      DropdownMenuItem(value: ThemePref.light, child: Text('Light')),
                      DropdownMenuItem(value: ThemePref.dark, child: Text('Dark')),
                    ],
                    onChanged: (v) => setState(() => _theme = v ?? ThemePref.system),
                    decoration: _fieldDecoration('Theme preference'),
                  ),
                ),

                // --- Language ---
                _SectionCard(
                  title: 'Language',
                  subtitle: 'App display language',
                  child: DropdownButtonFormField<LanguagePref>(
                    value: _lang,
                    items: const [
                      DropdownMenuItem(value: LanguagePref.en, child: Text('English')),
                      DropdownMenuItem(value: LanguagePref.bn, child: Text('Bangla (বাংলা)')),
                    ],
                    onChanged: (v) => setState(() => _lang = v ?? LanguagePref.en),
                    decoration: _fieldDecoration('Language'),
                  ),
                ),

                // --- Currency ---
                _SectionCard(
                  title: 'Currency',
                  subtitle: 'Price display currency',
                  child: DropdownButtonFormField<CurrencyPref>(
                    value: _currency,
                    items: const [
                      DropdownMenuItem(value: CurrencyPref.BDT, child: Text('৳ BDT — Bangladeshi Taka')),
                      DropdownMenuItem(value: CurrencyPref.INR, child: Text('₹ INR — Indian Rupee')),
                      DropdownMenuItem(value: CurrencyPref.USD, child: Text('\$ USD — US Dollar')),
                    ],
                    onChanged: (v) => setState(() => _currency = v ?? CurrencyPref.BDT),
                    decoration: _fieldDecoration('Currency'),
                  ),
                ),

                // --- Notifications ---
                _SectionCard(
                  title: 'Notifications',
                  subtitle: 'Promotions, price drops & order updates',
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Enable notifications'),
                    value: _notifications,
                    onChanged: (v) => setState(() => _notifications = v),
                  ),
                ),

                const SizedBox(height: 8),

                // --- Preview ---
                _SectionCard(
                  title: 'Preview',
                  subtitle: 'See how your settings will look',
                  child: _PreviewTile(
                    lang: _lang,
                    priceSample: _formatPrice(symbol, 1234.5),
                    notifications: _notifications,
                  ),
                ),
              ],
            ),
    );
  }

  String _formatPrice(String symbol, double value) {
    // simple formatting; you can replace with intl if needed
    final str = value.toStringAsFixed(2);
    return '$symbol$str';
  }

  InputDecoration _fieldDecoration(String label) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );
}

// ----- Small UI helpers -----
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[700])),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.lang,
    required this.priceSample,
    required this.notifications,
  });

  final LanguagePref lang;
  final String priceSample;
  final bool notifications;

  @override
  Widget build(BuildContext context) {
    final title = (lang == LanguagePref.bn)
        ? 'ডেমো কার্ড'
        : 'Demo Card';
    final line1 = (lang == LanguagePref.bn)
        ? 'নমুনা মূল্য: $priceSample'
        : 'Sample price: $priceSample';
    final line2 = (lang == LanguagePref.bn)
        ? 'নোটিফিকেশন: ${notifications ? 'চালু' : 'বন্ধ'}'
        : 'Notifications: ${notifications ? 'On' : 'Off'}';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.visibility),
      title: Text(title),
      subtitle: Text('$line1\n$line2'),
      isThreeLine: true,
    );
  }
}
