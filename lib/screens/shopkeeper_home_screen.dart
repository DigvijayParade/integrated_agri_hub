import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:integrated_agri_hub/services/user_service.dart';
import 'package:integrated_agri_hub/services/translation_service.dart';
import 'package:integrated_agri_hub/screens/welcome_screen.dart';

const _kGreen = Color(0xFF4A7C59);
const _kDarkGreen = Color(0xFF2A5934);
const _kCream = Color(0xFFF9F6F0);
const _kLightGreen = Color(0xFFF0F5E8);

class ShopkeeperHomeScreen extends StatefulWidget {
  const ShopkeeperHomeScreen({super.key});
  @override
  State<ShopkeeperHomeScreen> createState() => _ShopkeeperHomeScreenState();
}

class _ShopkeeperHomeScreenState extends State<ShopkeeperHomeScreen> {
  int _currentIndex = 0;
  String _shopName = 'Loading...';
  String _shopEmail = '';
  int _greenCoinsReceived = 0;
  double _todaySales = 0.0;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _shopSub;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  @override
  void dispose() {
    _shopSub?.cancel();
    super.dispose();
  }

  void _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final shopRef = FirebaseFirestore.instance.collection('shopkeepers').doc(user.uid);
    final initialDoc = await shopRef.get();
    final targetRef = initialDoc.exists
        ? shopRef
        : FirebaseFirestore.instance.collection('users').doc(user.uid);

    _shopSub = targetRef.snapshots().listen((doc) {
      if (mounted && doc.exists && doc.data() != null) {
        final data = doc.data()!;
        setState(() {
          _shopName = data['fullName'] ?? 'Shopkeeper';
          _shopEmail = data['email'] ?? user.email ?? '';
          _greenCoinsReceived = (data['greenCoinsReceived'] as num?)?.toInt() ?? 0;
          _todaySales = (data['todaySales'] as num?)?.toDouble() ?? 0.0;
        });
      }
    });
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(TranslationService.tr('logout')),
        content: Text(TranslationService.tr('logout_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(TranslationService.tr('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(TranslationService.tr('logout')),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      UserService().clearCache();
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const WelcomeScreen()), 
          (route) => false,
        );
      }
    }
  }

  Widget _buildCurrentScreen() {
    switch (_currentIndex) {
      case 0: return _HomeView(shopName: _shopName, greenCoins: _greenCoinsReceived, todaySales: _todaySales, onLogout: _logout);
      case 1: return const _MarketView();
      case 2: return const _HistoryView();
      case 3: return _MyQRView(shopName: _shopName);
      default: return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TranslationService(),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: _kCream,
          body: _buildCurrentScreen(),
          bottomNavigationBar: BottomAppBar(
            color: Colors.white,
            elevation: 12,
            shadowColor: Colors.black26,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              children: [
                Expanded(child: _buildNavItem(Icons.home_outlined, Icons.home, TranslationService.tr('home'), 0)),
                Expanded(child: _buildNavItem(Icons.storefront_outlined, Icons.storefront, TranslationService.tr('market'), 1)),
                Expanded(child: _buildNavItem(Icons.history_outlined, Icons.history, TranslationService.tr('history'), 2)),
                Expanded(child: _buildNavItem(Icons.qr_code_outlined, Icons.qr_code, TranslationService.tr('my_qr'), 3)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem(IconData icon, IconData activeIcon, String label, int index) {
    final sel = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(sel ? activeIcon : icon, color: sel ? _kGreen : Colors.grey.shade400, size: 24),
            const SizedBox(height: 3),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(color: sel ? _kGreen : Colors.grey.shade400, fontWeight: sel ? FontWeight.bold : FontWeight.w500, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// === HOME VIEW ===
class _HomeView extends StatelessWidget {
  final String shopName;
  final int greenCoins;
  final double todaySales;
  final VoidCallback onLogout;

  const _HomeView({required this.shopName, required this.greenCoins, required this.todaySales, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(TranslationService.tr('welcome_back'), style: const TextStyle(fontSize: 14, color: Colors.black54)),
                    const SizedBox(height: 2),
                    Text('$shopName \u{1F4C8}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _kDarkGreen)),
                  ],
                ),
                Row(
                  children: [
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.translate_rounded, color: _kDarkGreen),
                      tooltip: TranslationService.tr('language'),
                      onSelected: (lang) async {
                        TranslationService().setLanguage(lang);
                        try {
                          await UserService().updateProfile({'language': lang});
                        } catch (_) {}
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'English', child: Text('English')),
                        PopupMenuItem(value: 'Hindi (हिंदी)', child: Text('Hindi (हिंदी)')),
                        PopupMenuItem(value: 'Marathi (मराठी)', child: Text('Marathi (मराठी)')),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout, color: Colors.redAccent),
                      onPressed: onLogout,
                    ),
                  ],
                )
              ],
            ),
            const SizedBox(height: 32),
            
            // Metrics
            Row(
              children: [
                Expanded(child: _metricCard(TranslationService.tr('today_sales'), '₹ ${todaySales.toStringAsFixed(0)}', Icons.trending_up, Colors.orange)),
                const SizedBox(width: 12),
                Expanded(child: _metricCard(TranslationService.tr('green_coins'), '$greenCoins 🌿', Icons.eco, _kGreen)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.black54, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: _kDarkGreen)),
        ],
      ),
    );
  }
}

// === MARKET VIEW ===
class _MarketView extends StatefulWidget {
  const _MarketView();
  @override
  State<_MarketView> createState() => _MarketViewState();
}

class _MarketViewState extends State<_MarketView> {
  List<Map<String, dynamic>> _products = [];
  Map<String, int> _discounts = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMarketAndInventory();
  }

  void _loadMarketAndInventory() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final marketSnap = await FirebaseFirestore.instance.collection('market_prices').get();
    final invSnap = await FirebaseFirestore.instance.collection('shopkeeper_inventory').where('shopkeeper_id', isEqualTo: uid).get();
    
    final Map<String, int> discountsMap = {};
    for (var doc in invSnap.docs) {
      final data = doc.data();
      discountsMap[data['product_id'] as String] = (data['discountPercent'] as num).toInt();
    }

    final List<Map<String, dynamic>> loadedProds = [];
    for (var doc in marketSnap.docs) {
      final data = doc.data();
      loadedProds.add({
        'id': doc.id,
        'name': data['cropName'] ?? '',
        'price': data['currentPrice'] ?? 0.0,
      });
      if (!discountsMap.containsKey(doc.id)) {
        discountsMap[doc.id] = 0;
      }
    }

    if (mounted) {
      setState(() {
        _products = loadedProds;
        _discounts = discountsMap;
        _isLoading = false;
      });
    }
  }

  void _showDiscountDialog(String prodId, String prodName, int currentDiscount) {
    final TextEditingController discountCtrl = TextEditingController(text: currentDiscount.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Set Discount for $prodName'),
        content: TextField(
          controller: discountCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Discount % (0-60)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              int val = int.tryParse(discountCtrl.text) ?? 0;
              if (val < 0) val = 0;
              if (val > 60) val = 60;
              _updateDiscount(prodId, val.toDouble());
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _updateDiscount(String prodId, double val) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    
    final int newDiscount = val.toInt();
    setState(() {
      _discounts[prodId] = newDiscount;
    });

    try {
      final invRef = FirebaseFirestore.instance.collection('shopkeeper_inventory').doc('${uid}_$prodId');
      await invRef.set({
        'shopkeeper_id': uid,
        'product_id': prodId,
        'discountPercent': newDiscount,
        'stock_quantity': 100, // default
      }, SetOptions(merge: true));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving discount: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(TranslationService.tr('market_discounts'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _kDarkGreen)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.0),
            child: Text('Set the max Green Coin discount (up to 60%) for each CSV product.', style: TextStyle(color: Colors.black54, fontSize: 13)),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: _products.length,
              itemBuilder: (context, index) {
                final prod = _products[index];
                final prodId = prod['id'] as String;
                final discount = _discounts[prodId] ?? 0;
                final price = prod['price'] as num;
                final discountAmt = (price * discount / 100).toStringAsFixed(0);
                
                return GestureDetector(
                  onTap: () => _showDiscountDialog(prodId, prod['name'], discount),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(prod['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _kDarkGreen))),
                            Text('₹ $price', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Accept up to $discount% in Green Coins (Save ₹ $discountAmt)', style: const TextStyle(color: _kGreen, fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.edit, size: 14, color: Colors.black54),
                            const SizedBox(width: 4),
                            const Text('Tap to set discount', style: TextStyle(color: Colors.black54, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

// === HISTORY VIEW ===
class _HistoryView extends StatefulWidget {
  const _HistoryView();
  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView> {
  List<Map<String, dynamic>> _transactions = [];
  bool _loading = true;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _historySub;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _historySub?.cancel();
    super.dispose();
  }

  void _loadHistory() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }

    _historySub = FirebaseFirestore.instance
        .collection('green_coin_transactions')
        .where('receiver_id', isEqualTo: uid)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      final list = snap.docs.map((doc) => doc.data()).toList()
        ..sort((a, b) {
          final tsA = (a['timestamp'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
          final tsB = (b['timestamp'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
          return tsB.compareTo(tsA);
        });
      setState(() {
        _transactions = list;
        _loading = false;
      });
    }, onError: (_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(TranslationService.tr('transaction_history'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _kDarkGreen)),
          ),
          Expanded(
            child: _transactions.isEmpty ? Center(child: Text(TranslationService.tr('no_transactions_yet'))) : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _transactions.length,
              itemBuilder: (context, index) {
                final tx = _transactions[index];
                final rawName = (tx['sender_name'] ?? '').toString().trim();
                final name = rawName.isEmpty ? 'Unknown Farmer' : rawName;
                final coins = tx['amount_coins'] ?? 0;
                final rs = tx['equivalent_inr'] ?? 0;
                final ts = (tx['timestamp'] as Timestamp?)?.toDate();
                final timeStr = ts != null ? '${ts.day}/${ts.month}/${ts.year} ${ts.hour}:${ts.minute.toString().padLeft(2, '0')}' : 'Just now';

                return Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: _kLightGreen,
                        child: Text(name[0].toUpperCase(), style: const TextStyle(color: _kGreen, fontWeight: FontWeight.bold)),
                      ),
                      title: Text(name.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      subtitle: Text(timeStr, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('+$coins 🌿', style: const TextStyle(color: _kGreen, fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('Value: ₹ $rs', style: const TextStyle(color: Colors.black54, fontSize: 11)),
                        ],
                      ),
                    ),
                    const Divider(height: 16),
                  ],
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

// === MY QR VIEW ===
class _MyQRView extends StatelessWidget {
  final String shopName;
  const _MyQRView({required this.shopName});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown_shop_id';
    final qrData = jsonEncode({'shopUid': uid, 'shopName': shopName});

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(TranslationService.tr('store_qr_code'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: _kDarkGreen)),
              const SizedBox(height: 16),
              const Text('Farmers will scan this QR Code from their app to instantly transfer Green Coins to your wallet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 48),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white, 
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [BoxShadow(color: _kGreen.withOpacity(0.2), blurRadius: 30, spreadRadius: 5)],
                  border: Border.all(color: _kLightGreen, width: 4),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 240,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: _kDarkGreen),
                  dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: _kGreen),
                ),
              ),
              const SizedBox(height: 32),
              Text(shopName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _kDarkGreen)),
              const SizedBox(height: 8),
              const Text('Show this to accept Green Coins', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
