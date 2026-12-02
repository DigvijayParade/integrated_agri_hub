import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:integrated_agri_hub/models/quiz.dart';
import 'dart:async';
import 'dart:convert';
import 'package:integrated_agri_hub/models/app_notification.dart';
import 'package:integrated_agri_hub/screens/notifications_screen.dart';
import 'package:integrated_agri_hub/screens/qr_scanner_screen.dart';
import 'package:integrated_agri_hub/screens/education_feed_screen.dart';
import 'package:integrated_agri_hub/screens/tasks_screen.dart';
import 'package:integrated_agri_hub/services/user_service.dart';
import 'package:integrated_agri_hub/services/admin_service.dart';
import 'package:integrated_agri_hub/services/ai_service.dart';
import 'package:integrated_agri_hub/services/translation_service.dart';

const _kGreen = Color(0xFF4A7C59);
const _kDarkGreen = Color(0xFF2A5934);
const _kCream = Color(0xFFF9F6F0);
const _kLightGreen = Color(0xFFF0F5E8);

// === ROOT SHELL ===
class FarmerHomeScreen extends StatefulWidget {
  const FarmerHomeScreen({super.key});
  @override
  State<FarmerHomeScreen> createState() => _FarmerHomeScreenState();
}

class _FarmerHomeScreenState extends State<FarmerHomeScreen> {
  int _currentIndex = 0;
  
  final _userService = UserService();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userStreamSub;

  int _greenCoins = 0;
  int _streak = 0;
  int _quizzesCompleted = 0;
  List<String> _completedTasks = [];
  List<String> _pendingTasks = [];
  List<AppNotification> _notifications = [];
  final List<Map<String, dynamic>> _transactions = [];

  List<String> _registeredCrops = [];
  String _farmerName = 'Loading...';
  String _farmerEmail = '';
  String _farmerState = '';
  String _farmerDistrict = '';
  double _farmerFieldSize = 0.0;
  final List<Quiz> _archivedQuizzes = [];


  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();
    _subscribeToUserStream();
    _grantDailyLoginBonus();
  }

  void _subscribeToUserStream() {
    final stream = _userService.userStream();
    if (stream == null) return;
    _userStreamSub = stream.listen((snapshot) {
      if (!mounted || !snapshot.exists) return;
      final data = snapshot.data()!;
      setState(() {
        _farmerName = data['fullName'] ?? 'Farmer';
        _farmerEmail = data['email'] ?? '';
        _farmerState = data['state'] ?? 'Maharashtra';
        _farmerDistrict = data['district'] ?? '';
        _farmerFieldSize = (data['fieldSize'] as num?)?.toDouble() ?? 0.0;
        _greenCoins = data['greenCoins'] as int? ?? 0;
        _streak = data['streak'] as int? ?? 0;
        _quizzesCompleted = data['quizzesCompleted'] as int? ?? 0;
        if (data['selectedCrops'] != null) {
          _registeredCrops = List<String>.from(data['selectedCrops']);
        }
        if (data['completedTasks'] != null) {
          _completedTasks = List<String>.from(data['completedTasks']);
        }
        if (data['pendingTasks'] != null) {
          _pendingTasks = List<String>.from(data['pendingTasks']);
        }
      });
    });
  }

  void _grantDailyLoginBonus() async {
    final granted = await _userService.checkAndGrantDailyLoginBonus();
    if (granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🌿 Daily login bonus: +10 Green Coins!'),
          backgroundColor: Color(0xFF4A7C59),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void dispose() {
    _userStreamSub?.cancel();
    _notificationTimer?.cancel();
    super.dispose();
  }

  void _addCoins(int amount, String reason) async {
    // Save to Firestore (stream will update UI automatically)
    await _userService.addCoins(amount);
    _logTransaction(amount, reason);
  }

  void _logTransaction(int amount, String reason) {
    if (mounted) {
      final now = DateTime.now();
      final dt = '${now.day} ${_monthName(now.month)} ${now.year}, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      setState(() {
        _transactions.insert(0, {
          'name': reason,
          'dt': dt,
          'id': '#${90000 + _transactions.length}',
          'amount': '+$amount',
          'credit': true,
        });
      });
    }
  }

  String _monthName(int m) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return months[m - 1];
  }

  Widget _buildCurrentScreen() {
    switch (_currentIndex) {
      case 0: return _DashboardView(
          greenCoins: _greenCoins,
          streak: _streak,
          farmerName: _farmerName,
          registeredCrops: _registeredCrops,
          completedTasks: _completedTasks,
          onShowProfile: () => _showProfileModal(
            context: context,
            greenCoins: _greenCoins,
            transactions: _transactions,
            crops: _registeredCrops,
            farmerName: _farmerName,
            farmerEmail: _farmerEmail,
            farmerState: _farmerState,
            farmerDistrict: _farmerDistrict,
            farmerFieldSize: _farmerFieldSize,
            onUpdateCrops: (c) => setState(() => _registeredCrops = c),
          ),
          onAddCoins: _addCoins,
          onLogTransaction: _logTransaction,
          completedQuizzesCount: _quizzesCompleted,
          notifications: _notifications,
          onOpenNotifications: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => NotificationsScreen(
                  notifications: _notifications,
                  onNotificationsRead: () {
                    setState(() {});
                  },
                ),
              ),
            );
          },
        );
      case 1: return _MarketView(
          farmerState: _farmerState,
          farmerDistrict: _farmerDistrict,
        );
      case 2: return TasksScreen(
          completedTasks: _completedTasks,
          pendingTasks: _pendingTasks,
          farmerId: _userService.currentUid ?? '',
          farmerName: _farmerName,
          farmerEmail: _farmerEmail,
          farmerState: _farmerState,
          farmerDistrict: _farmerDistrict,
          registeredCrops: _registeredCrops,
        );
      case 3: return EducationFeedScreen(
          selectedCrops: _registeredCrops,
        );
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
          floatingActionButton: FloatingActionButton(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const QRScannerScreen()),
              );
              if (!context.mounted) return;
              if (result != null) _showScanResultDialog(context, result.toString());
            },
            backgroundColor: _kGreen,
            elevation: 6,
            shape: const CircleBorder(),
            child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 28),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          bottomNavigationBar: BottomAppBar(
            color: Colors.white,
            shape: const CircularNotchedRectangle(),
            notchMargin: 10.0,
            elevation: 12,
            shadowColor: Colors.black26,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
                children: [
                  Expanded(child: _buildNavItem(Icons.home_outlined, Icons.home, TranslationService.tr('dashboard'), 0)),
                  Expanded(child: _buildNavItem(Icons.storefront_outlined, Icons.storefront, TranslationService.tr('market_prices'), 1)),
                  const SizedBox(width: 56),
                  Expanded(child: _buildNavItem(Icons.assignment_outlined, Icons.assignment, TranslationService.tr('tasks'), 2)),
                  Expanded(child: _buildNavItem(Icons.school_outlined, Icons.school, TranslationService.tr('education'), 3)),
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
            Icon(sel ? activeIcon : icon, color: sel ? _kGreen : Colors.grey.shade400, size: 22),
            const SizedBox(height: 2),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: sel ? _kGreen : Colors.grey.shade400,
                      fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                      fontSize: 10)),
            ),
          ],
        ),
      ),
    );
  }

  void _showScanResultDialog(BuildContext context, String value) async {
    try {
      final Map<String, dynamic> data = jsonDecode(value);
      final shopUid = data['shopUid'] ?? data['uid'];
      
      if (shopUid == null) throw Exception("Invalid KrishiVed Shop QR");

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      // Verify shopkeeper exists and retrieve actual name
      var shopDoc = await FirebaseFirestore.instance.collection('shopkeepers').doc(shopUid).get();
      if (!shopDoc.exists) {
        shopDoc = await FirebaseFirestore.instance.collection('users').doc(shopUid).get();
      }
      
      if (!shopDoc.exists) {
        if (context.mounted) Navigator.pop(context);
        throw Exception("Invalid KrishiVed Shop QR");
      }
      
      final String realShopName = shopDoc.data()?['fullName'] ?? 'Unknown Store';

      // Fetch shopkeeper's discounted products
      final invSnap = await FirebaseFirestore.instance.collection('shopkeeper_inventory').where('shopkeeper_id', isEqualTo: shopUid).get();
      final marketSnap = await FirebaseFirestore.instance.collection('market_prices').get();
      final marketPrices = {for (var doc in marketSnap.docs) doc.id: doc.data()};

      if (!context.mounted) return;
      Navigator.pop(context); // pop loading

      List<Map<String, dynamic>> availableProducts = [];
      for (var inv in invSnap.docs) {
        final invData = inv.data();
        final productId = invData['product_id'];
        final discount = (invData['discountPercent'] as num?)?.toInt() ?? 0;
        final market = marketPrices[productId];

        if (market != null && discount > 0) {
          final originalPrice = (market['currentPrice'] as num).toDouble();
          // Green Coins redeem the discount portion (10 Coins = ₹1), capped to a realistic token range
          final discountRupees = originalPrice * discount / 100;
          final targetCoins = (discountRupees / 10).round().clamp(10, 250);
          final coinsToPay = (_greenCoins > 0 && _greenCoins < targetCoins)
              ? _greenCoins
              : targetCoins;

          availableProducts.add({
            'product_id': productId,
            'cropName': market['cropName'],
            'original_price': originalPrice,
            'discount': discount,
            'discounted_price': coinsToPay,
          });
        }
      }

      showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Purchase from $realShopName', style: const TextStyle(color: _kDarkGreen)),
            content: SizedBox(
              width: double.maxFinite,
              child: availableProducts.isEmpty 
                ? const Text("This shopkeeper has no active discounts.")
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: availableProducts.length,
                    itemBuilder: (_, i) {
                      final prod = availableProducts[i];
                      return ListTile(
                        title: Text(prod['cropName']),
                        subtitle: Text('Discount: ${prod['discount']}%, Pay: ${prod['discounted_price']} Coins'),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: _kGreen),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _processTransaction(context, shopUid, realShopName, prod);
                          },
                          child: const Text("Buy", style: TextStyle(color: Colors.white)),
                        ),
                      );
                    },
                  ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ],
          );
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid QR Code scanned.')));
    }
  }

  void _processTransaction(BuildContext context, String shopUid, String shopName, Map<String, dynamic> prod) async {
    final farmerUid = FirebaseAuth.instance.currentUser?.uid;
    if (farmerUid == null) return;

    final requestedCoins = prod['discounted_price'] as int;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final db = FirebaseFirestore.instance;
      int transferredCoins = requestedCoins;

      await db.runTransaction((transaction) async {
        var farmerDoc = await transaction.get(db.collection('farmers').doc(farmerUid));
        if (!farmerDoc.exists) {
          farmerDoc = await transaction.get(db.collection('users').doc(farmerUid));
        }

        var shopDoc = await transaction.get(db.collection('shopkeepers').doc(shopUid));
        if (!shopDoc.exists) {
          shopDoc = await transaction.get(db.collection('users').doc(shopUid));
        }

        if (!farmerDoc.exists) {
          throw Exception("Farmer account not found in database.");
        }
        if (!shopDoc.exists) {
          throw Exception("Shopkeeper account not found in database.");
        }

        final int farmerCoins = (farmerDoc.data()?['greenCoins'] as num?)?.toInt() ?? 0;
        final int shopCoins = (shopDoc.data()?['greenCoinsReceived'] as num?)?.toInt() ?? 0;
        final double shopSales = (shopDoc.data()?['todaySales'] as num?)?.toDouble() ?? 0.0;

        if (farmerCoins <= 0) {
          throw Exception("You have 0 Green Coins. Complete daily tasks or quizzes to earn coins.");
        }

        transferredCoins = farmerCoins >= requestedCoins ? requestedCoins : farmerCoins;

        transaction.update(farmerDoc.reference, {'greenCoins': farmerCoins - transferredCoins});

        transaction.update(shopDoc.reference, {
          'greenCoinsReceived': shopCoins + transferredCoins,
          'todaySales': shopSales + (transferredCoins * 0.1),
        });

        final txRef = db.collection('green_coin_transactions').doc();
        transaction.set(txRef, {
          'sender_id': farmerUid,
          'sender_name': farmerDoc.data()?['fullName'] ?? 'Farmer',
          'receiver_id': shopUid,
          'receiver_name': shopName,
          'amount_coins': transferredCoins,
          'equivalent_inr': transferredCoins * 0.1,
          'transaction_type': 'purchase',
          'product_name': prod['cropName'],
          'timestamp': FieldValue.serverTimestamp(),
        });

        final farmerTxRef = db.collection('farmers').doc(farmerUid).collection('transactions').doc();
        transaction.set(farmerTxRef, {
          'name': 'Paid to $shopName (${prod['cropName']})',
          'amount': '-$transferredCoins',
          'credit': false,
          'dt': DateTime.now().toIso8601String(),
          'timestamp': FieldValue.serverTimestamp(),
        });
      });

      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // pop loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Purchase Successful! Transferred $transferredCoins Green Coins to $shopName.'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _logTransaction(-transferredCoins, 'Bought ${prod['cropName']} from $shopName');
    } catch (e) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // pop loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Transaction Failed: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

// === TASKS DATA MODEL ===
class TaskItem {
  final String id;
  final String title;
  final String description;
  final int reward;
  String status; // 'Not Started', 'Pending Verification', 'Approved'
  String? mockImagePath;

  TaskItem({
    required this.id,
    required this.title,
    required this.description,
    required this.reward,
    this.status = 'Not Started',
    this.mockImagePath,
  });
}

// === DASHBOARD VIEW ===
class _DashboardView extends StatefulWidget {
  final int greenCoins;
  final int streak;
  final String farmerName;
  final List<String> registeredCrops;
  final List<String> completedTasks;
  final VoidCallback onShowProfile;
  final void Function(int, String) onAddCoins;
  final void Function(int, String) onLogTransaction;
  final int completedQuizzesCount;
  final List<AppNotification> notifications;
  final VoidCallback onOpenNotifications;

  const _DashboardView({
    required this.greenCoins,
    required this.streak,
    required this.farmerName,
    required this.registeredCrops,
    required this.completedTasks,
    required this.onShowProfile,
    required this.onAddCoins,
    required this.onLogTransaction,
    required this.completedQuizzesCount,
    required this.notifications,
    required this.onOpenNotifications,
  });

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  List<TaskItem> _tasks = [];
  bool _tasksLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTasksFromFirestore();
  }

  @override
  void didUpdateWidget(_DashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reload tasks if crops changed
    if (oldWidget.registeredCrops != widget.registeredCrops) {
      _loadTasksFromFirestore();
    }
  }

  void _loadTasksFromFirestore() async {
    if (widget.registeredCrops.isEmpty) {
      if (mounted) setState(() { _tasks = []; _tasksLoading = false; });
      return;
    }
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('tasks')
          .where('crop', whereIn: widget.registeredCrops)
          .where('active', isEqualTo: true)
          .get();
      if (mounted) {
        setState(() {
          _tasks = snapshot.docs.map((doc) {
            final d = doc.data();
            return TaskItem(
              id: doc.id,
              title: d['title'] ?? '',
              description: d['description'] ?? '',
              reward: d['coinsReward'] as int? ?? 0,
            );
          }).where((task) => !widget.completedTasks.contains(task.id)).toList();
          _tasksLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _tasksLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onShowProfile,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(TranslationService.tr('namaste'), style: const TextStyle(fontSize: 14, color: Colors.black54)),
                        const SizedBox(height: 2),
                        Text('${widget.farmerName} \u{1F33E}',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _kDarkGreen),
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    PopupMenuButton<String>(
                      tooltip: TranslationService.tr('language'),
                      icon: const Icon(Icons.translate_rounded, color: _kDarkGreen, size: 22),
                      onSelected: (lang) {
                        TranslationService().setLanguage(lang);
                        UserService().updateProfile({'language': TranslationService().currentLanguageCode});
                      },
                      itemBuilder: (_) => const ['English', 'Hindi (हिंदी)', 'Marathi (मराठी)']
                          .map((lang) => PopupMenuItem<String>(
                                value: lang,
                                child: Row(
                                  children: [
                                    Icon(
                                      TranslationService().currentLanguageName == lang
                                          ? Icons.check_circle
                                          : Icons.language,
                                      size: 16,
                                      color: _kGreen,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(lang, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ))
                          .toList(),
                    ),
                    Stack(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.notifications_outlined, color: _kDarkGreen, size: 28),
                          onPressed: widget.onOpenNotifications,
                        ),
                        if (widget.notifications.any((n) => !n.isRead))
                          Positioned(
                            right: 8,
                            top: 8,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                              constraints: const BoxConstraints(minWidth: 10, minHeight: 10),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: widget.onShowProfile,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.6), width: 1.5),
                          boxShadow: [BoxShadow(color: const Color(0xFFD4AF37).withValues(alpha: 0.2), blurRadius: 12)],
                        ),
                        child: Row(children: [
                          const Icon(Icons.eco, color: _kGreen, size: 18),
                          const SizedBox(width: 6),
                          Text('${widget.greenCoins} \u{1FAA9}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kDarkGreen)),
                        ]),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Quick Progress
            Text(TranslationService.tr('quick_progress'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _kDarkGreen)),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(children: [
                _progressCard(TranslationService.tr('today_streak'), '${widget.streak} ${TranslationService.tr('days')}', widget.streak > 0 ? TranslationService.tr('keep_it_up') : TranslationService.tr('start_streak'), Icons.local_fire_department, Colors.orange),
                const SizedBox(width: 14),
                _progressCard(TranslationService.tr('quizzes_done'), '${widget.completedQuizzesCount}', TranslationService.tr('complete_to_earn'), Icons.assignment_turned_in, _kGreen),
                const SizedBox(width: 14),
                _progressCard(
                  TranslationService.tr('tasks_pending'), 
                  '${_tasks.where((t) => t.status != 'Approved').length}', 
                  TranslationService.tr('complete_for_rewards'), 
                  Icons.pending_actions, 
                  Colors.blueAccent,
                ),
              ]),
            ),
            const SizedBox(height: 28),

            // Real-life Tasks Window
            Text(TranslationService.tr('real_life_tasks'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _kDarkGreen)),
            const SizedBox(height: 12),
            if (_tasksLoading)
              const Center(child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: _kGreen),
              ))
            else if (_tasks.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Center(
                  child: Column(children: [
                    const Icon(Icons.assignment_outlined, size: 48, color: Colors.black26),
                    const SizedBox(height: 12),
                    Text(TranslationService.tr('no_tasks_yet'), style: const TextStyle(color: Colors.black45, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(TranslationService.tr('admin_will_assign'), style: const TextStyle(color: Colors.black38, fontSize: 13)),
                  ]),
                ),
              )
            else
              ..._tasks.map((task) => _buildTaskCard(task)),
            const SizedBox(height: 28),

            // Subsidies
            Text(TranslationService.tr('active_subsidies'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _kDarkGreen)),
            const SizedBox(height: 14),
            _subsidyCard(context, 'Neem Coated Urea', '50% Govt Subsidy applied \u2014 Gov. Price: \u20b9242/bag', 'Govt', Colors.green),
            _subsidyCard(context, 'Mahyco Hybrid Cotton Seeds', '\u20b9250 Cash Discount via Green Coins', 'Store', Colors.orange),
            _subsidyCard(context, 'N-P-K 19:19:19 Fertilizer', '20% Direct Benefit Transfer (DBT) Scheme', 'DBT', Colors.blue),
            _subsidyCard(context, 'Drip Irrigation Lateral Pipes', '80% State Subsidy for small farmers', 'State', Colors.teal),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskCard(TaskItem task) {
    Color statusColor = Colors.grey;
    String statusText = TranslationService.tr('not_started');
    IconData statusIcon = Icons.radio_button_unchecked;

    if (task.status == 'Pending Verification') {
      statusColor = Colors.orange;
      statusText = TranslationService.tr('under_admin_review');
      statusIcon = Icons.hourglass_empty;
    } else if (task.status == 'Approved') {
      statusColor = _kGreen;
      statusText = TranslationService.tr('verified_approved');
      statusIcon = Icons.check_circle;
    }

    final cachedTitle = TranslationService.getCachedDynamic(task.title);
    final cachedDesc = TranslationService.getCachedDynamic(task.description);
    final initialStrings = [
      cachedTitle ?? task.title,
      cachedDesc ?? task.description,
    ];

    return FutureBuilder<List<String>>(
      initialData: initialStrings,
      future: TranslationService().currentLanguageCode == 'en'
          ? Future.value([task.title, task.description])
          : Future.wait([
              TranslationService.translateDynamic(task.title),
              TranslationService.translateDynamic(task.description),
            ]),
      builder: (_, trSnap) {
        final displayTitle = trSnap.data?[0] ?? task.title;
        final displayDesc = trSnap.data?[1] ?? task.description;
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10)],
            border: Border.all(
              color: task.status == 'Approved' 
                  ? _kGreen.withValues(alpha: 0.3) 
                  : (task.status == 'Pending Verification' ? Colors.orange.withValues(alpha: 0.3) : Colors.transparent),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      displayTitle,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kDarkGreen),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Text('\u{1FAA9}', style: TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Text(
                          '+${task.reward} ${TranslationService.tr('coins')}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFFB8860B), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                displayDesc,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 16),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        statusText,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: statusColor, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (task.status == 'Not Started')
                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      final XFile? photo = await ImagePicker().pickImage(
                        source: ImageSource.camera,
                        imageQuality: 80,
                      );
                      if (photo != null && mounted) {
                        setState(() {
                          task.status = 'Pending Verification';
                          task.mockImagePath = photo.path;
                        });
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Photo captured! Verifying with Gemini AI...'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        
                        // Call Gemini Verification
                        final verified = await AiService().verifyTaskPhoto(photo.path, task.description);
                        
                        if (mounted) {
                          if (verified) {
                            bool canEarn = await UserService().canEarnTaskRewardToday();
                            await UserService().recordTaskCompletion(task.id, task.reward, canEarn);
                            
                            setState(() {
                              task.status = 'Approved';
                              // If they couldn't earn, it will disappear from UI when stream updates, 
                              // but let's visually mark it approved for a moment.
                            });
                            
                            if (canEarn) {
                              widget.onLogTransaction(task.reward, 'Task Verified: ${task.title}');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('AI Verification Success! Task Approved. +${task.reward} Coins!'),
                                  backgroundColor: _kGreen,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Task Verified! (Daily reward already claimed today)'),
                                  backgroundColor: _kGreen,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } else {
                            setState(() {
                              task.status = 'Not Started'; // Reset so they can try again
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('AI Verification Failed. Photo does not match task description. Please try again.'),
                                backgroundColor: Colors.redAccent,
                                behavior: SnackBarBehavior.floating,
                                duration: Duration(seconds: 4),
                              ),
                            );
                          }
                        }
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error accessing camera: $e'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                  label: Text(TranslationService.tr('take_photo_proof'), style: const TextStyle(color: Colors.white, fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                )
              else if (task.status == 'Pending Verification')
                const Flexible(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orange)),
                        SizedBox(width: 8),
                        Text('AI Verifying...', style: TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.done_all, color: _kGreen, size: 16),
                    const SizedBox(width: 4),
                    Text(TranslationService.tr('completed'), style: const TextStyle(color: _kGreen, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
            ],
          ),
        ],
      ),
        );
      },
    );
  }

  Widget _progressCard(String title, String value, String sub, IconData icon, Color color) {
    return Container(
      width: 155,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 22)),
        const SizedBox(height: 14),
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 3),
        Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 3),
        Text(sub, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      ]),
    );
  }

  Widget _subsidyCard(BuildContext ctx, String title, String sub, String tag, Color tagColor) {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: ctx,
          backgroundColor: Colors.transparent,
          builder: (_) => Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _kDarkGreen)),
              const SizedBox(height: 8),
              Text(sub, style: const TextStyle(fontSize: 15, color: Colors.black87)),
              const SizedBox(height: 16),
              const Text('How to Claim:', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _kDarkGreen)),
              const SizedBox(height: 8),
              const Text('1. Visit your registered local store.\n2. Tap the central QR scanner button.\n3. Scan the shopkeeper QR code.\n4. Ledger reflects the subsidy automatically.',
                  style: TextStyle(fontSize: 14, height: 1.6)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(backgroundColor: _kGreen,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('Got it', style: TextStyle(color: Colors.white, fontSize: 15)),
                ),
              ),
            ]),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10)],
        ),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kDarkGreen)),
            const SizedBox(height: 5),
            Text(sub, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ])),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: tagColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Text(tag, style: TextStyle(color: tagColor, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, size: 20, color: Colors.black38),
        ]),
      ),
    );
  }
}

// === PROFILE MODAL ===
void _showProfileModal({
  required BuildContext context,
  required int greenCoins,
  required List<Map<String, dynamic>> transactions,
  required List<String> crops,
  required String farmerName,
  required String farmerEmail,
  required String farmerState,
  required String farmerDistrict,
  required double farmerFieldSize,
  required void Function(List<String>) onUpdateCrops,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, sc) => _ProfileModal(
        scrollController: sc,
        greenCoins: greenCoins,
        transactions: transactions,
        crops: crops,
        farmerName: farmerName,
        farmerEmail: farmerEmail,
        farmerState: farmerState,
        farmerDistrict: farmerDistrict,
        farmerFieldSize: farmerFieldSize,
        onUpdateCrops: onUpdateCrops,
      ),
    ),
  );
}

class _ProfileModal extends StatefulWidget {
  final ScrollController? scrollController;
  final int greenCoins;
  final List<Map<String, dynamic>> transactions;
  final List<String> crops;
  final String farmerName;
  final String farmerEmail;
  final String farmerState;
  final String farmerDistrict;
  final double farmerFieldSize;
  final void Function(List<String>) onUpdateCrops;

  const _ProfileModal({
    this.scrollController,
    required this.greenCoins,
    required this.transactions,
    required this.crops,
    required this.farmerName,
    required this.farmerEmail,
    required this.farmerState,
    required this.farmerDistrict,
    required this.farmerFieldSize,
    required this.onUpdateCrops,
  });
  @override
  State<_ProfileModal> createState() => _ProfileModalState();
}

class _ProfileModalState extends State<_ProfileModal> {
  bool _showHistory = false;
  bool _isEditing = false;
  late String _selectedDistrict;
  late String _selectedState;
  late String _selectedLanguage;
  late TextEditingController _farmCtrl;

  final Map<String, List<String>> _districtsMap = {
    'Maharashtra': ['Pune', 'Nashik', 'Aurangabad', 'Nagpur', 'Amravati', 'Solapur', 'Kolhapur', 'Satara', 'Sangli', 'Latur', 'Nanded', 'Osmanabad'],
    'Punjab': ['Ludhiana', 'Amritsar', 'Jalandhar', 'Patiala', 'Bathinda', 'Hoshiarpur', 'Gurdaspur', 'Firozpur', 'Moga', 'Faridkot'],
    'Kerala': ['Thiruvananthapuram', 'Kochi', 'Kozhikode', 'Thrissur', 'Kollam', 'Kannur', 'Malappuram', 'Palakkad', 'Alappuzha', 'Idukki'],
  };
  final _states = ['Maharashtra', 'Punjab', 'Kerala'];
  final _langs = ['English', 'Hindi (हिंदी)', 'Marathi (मराठी)'];

  @override
  void initState() {
    super.initState();
    _selectedState = widget.farmerState.isNotEmpty ? widget.farmerState : 'Maharashtra';
    final availableDistricts = _districtsMap[_selectedState] ?? _districtsMap['Maharashtra']!;
    if (widget.farmerDistrict.isNotEmpty) {
      _selectedDistrict = widget.farmerDistrict;
    } else {
      _selectedDistrict = availableDistricts.first;
    }
    _selectedLanguage = TranslationService().currentLanguageName;
    _farmCtrl = TextEditingController(
      text: widget.farmerFieldSize > 0
          ? (widget.farmerFieldSize % 1 == 0
              ? widget.farmerFieldSize.toInt().toString()
              : widget.farmerFieldSize.toString())
          : '',
    );
  }

  @override
  void dispose() {
    _farmCtrl.dispose();
    super.dispose();
  }

  void _saveProfile() async {
    final sizeVal = double.tryParse(_farmCtrl.text.trim());
    TranslationService().setLanguage(_selectedLanguage);
    await UserService().updateProfile({
      'state': _selectedState,
      'district': _selectedDistrict,
      'fieldSize': sizeVal,
      'selectedCrops': widget.crops,
      'language': TranslationService().currentLanguageCode,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(TranslationService.tr('profile_updated')),
          backgroundColor: _kGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _otpDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          const Icon(Icons.security, color: _kDarkGreen), const SizedBox(width: 8),
          Expanded(child: Text(TranslationService.tr('aadhaar_reverify_title'), style: const TextStyle(fontSize: 16, color: _kDarkGreen))),
        ]),
        content: const Text('An OTP will be sent to your Aadhaar-linked mobile to unlock editing of Name or Phone.\n\n(Requires backend integration.)', style: TextStyle(fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(TranslationService.tr('close'))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(backgroundColor: _kGreen),
            child: const Text('Request OTP', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TranslationService(),
      builder: (context, _) {
        _selectedLanguage = TranslationService().currentLanguageName;
        final stateDistricts = _districtsMap[_selectedState] ?? [_selectedDistrict];
        if (!stateDistricts.contains(_selectedDistrict) && stateDistricts.isNotEmpty) {
          _selectedDistrict = stateDistricts.first;
        }

        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF8F9FA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: widget.scrollController,
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 24),
            children: [
              const SizedBox(height: 12),
              Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),

              // Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(
                    child: Text(
                      TranslationService.tr('farmer_profile'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kDarkGreen),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      if (_isEditing) {
                        _saveProfile();
                      }
                      setState(() => _isEditing = !_isEditing);
                    },
                    icon: Icon(_isEditing ? Icons.check_circle : Icons.edit, size: 16, color: _kGreen),
                    label: Text(
                      _isEditing ? TranslationService.tr('save') : TranslationService.tr('edit_profile'),
                      style: const TextStyle(color: _kGreen, fontWeight: FontWeight.w600),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),

              // Identity card
              _card(children: [
                Row(children: [
                  const CircleAvatar(radius: 30, backgroundColor: _kLightGreen,
                      child: Icon(Icons.person, size: 32, color: _kGreen)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(
                        child: Text(
                          widget.farmerName.isEmpty ? TranslationService.tr('farmer') : widget.farmerName,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kDarkGreen),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.qr_code, color: _kGreen, size: 22),
                        onPressed: () => _showQr(context),
                        padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                      ),
                    ]),
                    Text(widget.farmerEmail, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _kGreen.withValues(alpha: 0.4))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.verified_user, size: 12, color: _kGreen), const SizedBox(width: 4),
                        Text(TranslationService.tr('aadhaar_verified'), style: const TextStyle(fontSize: 11, color: _kGreen, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ])),
                ]),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _otpDialog,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade200)),
                    child: Row(children: [
                      const Icon(Icons.lock_outline, size: 15, color: Colors.black45), const SizedBox(width: 8),
                      Expanded(child: Text(TranslationService.tr('aadhaar_locked_note'),
                          style: const TextStyle(fontSize: 12, color: Colors.black45))),
                    ]),
                  ),
                ),
              ]),

              // DBT Banner
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF0D47A1)]),
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.account_balance, color: Colors.white, size: 22), const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(TranslationService.tr('dbt_bank_active'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(TranslationService.tr('dbt_enabled_desc'), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ])),
                    const Icon(Icons.check_circle, color: Colors.greenAccent, size: 20),
                  ]),
                ),
              ),
              const SizedBox(height: 12),

              // Farm Details
              _card(title: TranslationService.tr('farm_details'), children: [
                _isEditing
                    ? _dropRow(Icons.location_on_outlined, TranslationService.tr('state'), _selectedState, _states,
                        (v) => setState(() {
                          _selectedState = v!;
                          final newDistricts = _districtsMap[_selectedState] ?? [];
                          if (newDistricts.isNotEmpty) _selectedDistrict = newDistricts.first;
                        }))
                    : _infoRow(Icons.location_on_outlined, TranslationService.tr('state'), _selectedState),
                const Divider(height: 20),
                _isEditing
                    ? _dropRow(Icons.map_outlined, TranslationService.tr('primary_district'), _selectedDistrict, stateDistricts,
                        (v) => setState(() => _selectedDistrict = v!))
                    : _infoRow(Icons.map_outlined, TranslationService.tr('primary_district'), _selectedDistrict),
                const Divider(height: 20),
                _isEditing
                    ? _tfRow(Icons.landscape_outlined, TranslationService.tr('farm_size_label'), _farmCtrl, TranslationService.tr('acres'))
                    : _infoRow(Icons.landscape_outlined, TranslationService.tr('farm_size_label'),
                        _farmCtrl.text.isEmpty ? TranslationService.tr('not_specified') : '${_farmCtrl.text} ${TranslationService.tr('acres')}'),
                const Divider(height: 20),
                _dropRow(Icons.language_outlined, TranslationService.tr('language'), _selectedLanguage, _langs,
                    (v) {
                      if (v != null) {
                        setState(() => _selectedLanguage = v);
                        TranslationService().setLanguage(v);
                        UserService().updateProfile({'language': TranslationService().currentLanguageCode});
                      }
                    }),
              ]),

              // Crops
              _card(title: TranslationService.tr('registered_crops'), children: [
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: widget.crops.map((c) => Chip(
                    label: Text(c, style: const TextStyle(fontSize: 12, color: _kDarkGreen)),
                    backgroundColor: _kLightGreen, side: BorderSide.none,
                    onDeleted: _isEditing ? () {
                      final newCrops = List<String>.from(widget.crops)..remove(c);
                      widget.onUpdateCrops(newCrops);
                    } : null,
                  )).toList(),
                ),
              ]),

              // Wallet
              _card(children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_kGreen, _kDarkGreen]),
                      borderRadius: BorderRadius.circular(14)),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(TranslationService.tr('green_coins_wallet'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      const Icon(Icons.account_balance_wallet, color: Colors.white70, size: 18),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Text('${widget.greenCoins}', style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      const Text('\u{1FAA9}', style: TextStyle(fontSize: 26)),
                    ]),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () => setState(() => _showHistory = !_showHistory),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(TranslationService.tr('transaction_history'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                        Icon(_showHistory ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: Colors.white),
                      ]),
                    ),
                    if (_showHistory) ...[
                      const Divider(color: Colors.white24, height: 20),
                      ...widget.transactions.map((tx) => _txRow(tx)),
                    ],
                  ]),
                ),
              ]),

              // Actions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(backgroundColor: _kLightGreen,
                        child: Icon(Icons.qr_code_scanner, color: _kGreen, size: 20)),
                    title: Text(TranslationService.tr('scan_qr_code'), style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(TranslationService.tr('scan_shopkeeper_qr_sub'), style: const TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      Navigator.pop(context);
                      final result = await Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const QRScannerScreen()));
                      if (!context.mounted) return;
                      if (result != null) {
                        Future.delayed(const Duration(milliseconds: 300), () {
                          if (!context.mounted) return;
                          showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              title: const Text('Scanned Value', style: TextStyle(color: _kDarkGreen)),
                              content: Text('$result\n\nProceed with transaction?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context), child: Text(TranslationService.tr('cancel'))),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Transaction Processed!')));
                                  },
                                  style: ElevatedButton.styleFrom(backgroundColor: _kGreen),
                                  child: const Text('Proceed', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );
                        });
                      }
                    },
                  ),
                  const Divider(height: 4),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(backgroundColor: Color(0xFFFFEBEE),
                        child: Icon(Icons.logout, color: Colors.red, size: 20)),
                    title: Text(TranslationService.tr('logout'), style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.red)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.red),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(TranslationService.tr('logout')),
                          content: Text(TranslationService.tr('logout_confirm')),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(TranslationService.tr('cancel')),
                            ),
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
                        if (context.mounted) {
                          Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
                        }
                      }
                    },
                  ),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card({String? title, required List<Widget> children}) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8)],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title != null) ...[
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                color: Colors.black45, letterSpacing: 0.5)),
            const SizedBox(height: 12),
          ],
          ...children,
        ]),
      );

  Widget _infoRow(IconData icon, String label, String value, {bool locked = false}) => Row(children: [
        Icon(icon, size: 18, color: Colors.black45), const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
        ])),
        if (locked) const Icon(Icons.lock, size: 14, color: Colors.black26),
      ]);

  Widget _dropRow(IconData icon, String label, String value, List<String> items, ValueChanged<String?> cb) =>
      Row(children: [
        Icon(icon, size: 18, color: _kGreen), const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45)),
          DropdownButton<String>(
            value: value, isExpanded: true, isDense: true,
            underline: Container(height: 1, color: _kGreen.withValues(alpha: 0.3)),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
            items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
            onChanged: cb,
          ),
        ])),
      ]);

  Widget _tfRow(IconData icon, String label, TextEditingController ctrl, String suffix) => Row(children: [
        Icon(icon, size: 18, color: _kGreen), const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45)),
          TextFormField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
            decoration: InputDecoration(
              isDense: true, suffixText: suffix,
              suffixStyle: const TextStyle(color: Colors.black54, fontSize: 13),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _kGreen.withValues(alpha: 0.3))),
              focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: _kGreen)),
            ),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ])),
      ]);

  Widget _txRow(Map<String, dynamic> tx) {
    final isCredit = tx['credit'] as bool;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: isCredit ? Colors.greenAccent.withValues(alpha: 0.2) : Colors.redAccent.withValues(alpha: 0.2),
          child: Icon(isCredit ? Icons.arrow_downward : Icons.arrow_upward, size: 14,
              color: isCredit ? Colors.greenAccent : Colors.redAccent),
        ),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tx['name'] as String, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text('${tx['dt']}  \u2022  ID: ${tx['id']}',
              style: const TextStyle(color: Colors.white54, fontSize: 10)),
        ])),
        Text('${tx['amount']} \u{1FAA9}',
            style: TextStyle(
                color: isCredit ? Colors.greenAccent : Colors.redAccent,
                fontWeight: FontWeight.bold, fontSize: 13)),
      ]),
    );
  }

  void _showQr(BuildContext ctx) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final name = widget.farmerName;
    final qrData = '{"uid":"$uid","name":"$name"}';

    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(TranslationService.tr('my_qr_code'), textAlign: TextAlign.center,
            style: const TextStyle(color: _kDarkGreen, fontSize: 16)),
        content: Container(
          width: 200, height: 200,
          decoration: BoxDecoration(color: Colors.white,
              border: Border.all(color: _kGreen, width: 4), borderRadius: BorderRadius.circular(12)),
          child: Center(
            child: QrImageView(
              data: qrData,
              version: QrVersions.auto,
              size: 160.0,
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(TranslationService.tr('close')))],
      ),
    );
  }
}

// === MARKET VIEW ===
class _MarketView extends StatefulWidget {
  final String farmerState;
  final String farmerDistrict;

  const _MarketView({
    required this.farmerState,
    required this.farmerDistrict,
  });

  @override
  State<_MarketView> createState() => _MarketViewState();
}

class _MarketViewState extends State<_MarketView> {
  static const String _allCitiesValue = '__ALL__';
  String _searchQuery = '';
  late String _selectedState;
  String? _selectedDistrict;
  bool _userChangedState = false;
  bool _userChangedDistrict = false;
  final AdminService _adminService = AdminService();

  static const Map<String, List<String>> _stateDistrictsMap = {
    'Maharashtra': [
      "Ahmednagar", "Akola", "Amravati", "Aurangabad", "Beed", "Bhandara",
      "Buldhana", "Chandrapur", "Chhatrapati Sambhajinagar", "Dhule",
      "Gadchiroli", "Gondia", "Hingoli", "Jalgaon", "Jalna", "Kolhapur",
      "Latur", "Mumbai City", "Mumbai Suburban", "Nagpur", "Nanded",
      "Nandurbar", "Nashik", "Osmanabad", "Palghar", "Parbhani", "Pune",
      "Raigad", "Ratnagiri", "Sangli", "Satara", "Sindhudurg", "Solapur",
      "Thane", "Wardha", "Washim", "Yavatmal"
    ],
    'Punjab': [
      'Ludhiana', 'Amritsar', 'Jalandhar', 'Patiala', 'Bathinda',
      'Hoshiarpur', 'Gurdaspur', 'Firozpur', 'Moga', 'Faridkot'
    ],
    'Kerala': [
      'Thiruvananthapuram', 'Kochi', 'Kozhikode', 'Thrissur', 'Kollam',
      'Kannur', 'Malappuram', 'Palakkad', 'Alappuzha', 'Idukki'
    ],
  };

  @override
  void initState() {
    super.initState();
    _selectedState = widget.farmerState.trim().isNotEmpty
        ? widget.farmerState.trim()
        : 'Maharashtra';
    _selectedDistrict = widget.farmerDistrict.trim().isNotEmpty
        ? widget.farmerDistrict.trim()
        : null;
    _adminService.addListener(_onAdminUpdate);
  }

  @override
  void didUpdateWidget(_MarketView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_userChangedState &&
        widget.farmerState.trim().isNotEmpty &&
        widget.farmerState.trim() != oldWidget.farmerState.trim()) {
      setState(() {
        _selectedState = widget.farmerState.trim();
        if (!_userChangedDistrict) {
          _selectedDistrict = widget.farmerDistrict.trim().isNotEmpty
              ? widget.farmerDistrict.trim()
              : null;
        }
      });
    } else if (!_userChangedDistrict &&
        widget.farmerDistrict.trim().isNotEmpty &&
        widget.farmerDistrict.trim() != oldWidget.farmerDistrict.trim()) {
      setState(() {
        _selectedDistrict = widget.farmerDistrict.trim();
      });
    }
  }

  @override
  void dispose() {
    _adminService.removeListener(_onAdminUpdate);
    super.dispose();
  }

  void _onAdminUpdate() {
    if (mounted) setState(() {});
  }

  List<String> _availableStates() {
    final set = <String>{
      ..._stateDistrictsMap.keys,
      if (widget.farmerState.trim().isNotEmpty) widget.farmerState.trim(),
      ..._adminService.marketPrices
          .map((e) => e.state.trim())
          .where((s) => s.isNotEmpty),
    };
    final list = set.toList()..sort();
    return list;
  }

  List<String> _districtsForState(String state) {
    final lowerState = state.trim().toLowerCase();
    final matchedKey = _stateDistrictsMap.keys.firstWhere(
      (k) => k.toLowerCase() == lowerState,
      orElse: () => '',
    );
    final merged = <String, String>{};
    if (matchedKey.isNotEmpty) {
      for (final d in _stateDistrictsMap[matchedKey]!) {
        merged[d.toLowerCase()] = d;
      }
    }
    for (final item in _adminService.marketPrices) {
      if (item.state.trim().toLowerCase() == lowerState &&
          item.district.trim().isNotEmpty) {
        final d = item.district.trim();
        merged.putIfAbsent(d.toLowerCase(), () => d);
      }
    }
    if (widget.farmerState.trim().toLowerCase() == lowerState &&
        widget.farmerDistrict.trim().isNotEmpty) {
      final d = widget.farmerDistrict.trim();
      merged.putIfAbsent(d.toLowerCase(), () => d);
    }
    final list = merged.values.toList()..sort();
    return list;
  }

  final _db = [
    {'cropName': 'Soybean',     'state': 'Maharashtra', 'district': 'Latur',      'price': '\u20b94,600/Quintal', 'trend': true,  'lastUpdated': 'Updated Today'},
    {'cropName': 'Sugarcane',   'state': 'Maharashtra', 'district': 'Latur',      'price': '\u20b93,200/Ton',     'trend': false, 'lastUpdated': 'Updated Today'},
    {'cropName': 'Tur Dal',     'state': 'Maharashtra', 'district': 'Latur',      'price': '\u20b96,800/Quintal', 'trend': true,  'lastUpdated': 'Updated Yesterday'},
    {'cropName': 'Cotton',      'state': 'Maharashtra', 'district': 'Wardha',     'price': '\u20b97,100/Quintal', 'trend': true,  'lastUpdated': 'Updated Today'},
    {'cropName': 'Soybean',     'state': 'Maharashtra', 'district': 'Wardha',     'price': '\u20b94,550/Quintal', 'trend': false, 'lastUpdated': 'Updated 2 days ago'},
    {'cropName': 'Orange',      'state': 'Maharashtra', 'district': 'Nagpur',     'price': '\u20b94,200/Quintal', 'trend': true,  'lastUpdated': 'Updated Today'},
    {'cropName': 'Wheat',       'state': 'Maharashtra', 'district': 'Nashik',     'price': '\u20b92,350/Quintal', 'trend': true,  'lastUpdated': 'Updated Yesterday'},
    {'cropName': 'Grapes',      'state': 'Maharashtra', 'district': 'Nashik',     'price': '\u20b98,500/Quintal', 'trend': true,  'lastUpdated': 'Updated Today'},
    {'cropName': 'Onion',       'state': 'Maharashtra', 'district': 'Nashik',     'price': '\u20b91,800/Quintal', 'trend': false, 'lastUpdated': 'Updated Today'},
    {'cropName': 'Banana',      'state': 'Maharashtra', 'district': 'Jalgaon',    'price': '\u20b92,100/Quintal', 'trend': true,  'lastUpdated': 'Updated Today'},
    {'cropName': 'Cotton',      'state': 'Maharashtra', 'district': 'Jalgaon',    'price': '\u20b97,050/Quintal', 'trend': false, 'lastUpdated': 'Updated 2 days ago'},
    {'cropName': 'Pomegranate', 'state': 'Maharashtra', 'district': 'Solapur',    'price': '\u20b99,200/Quintal', 'trend': true,  'lastUpdated': 'Updated Today'},
    {'cropName': 'Soybean',     'state': 'Maharashtra', 'district': 'Aurangabad', 'price': '\u20b94,520/Quintal', 'trend': true,  'lastUpdated': 'Updated Yesterday'},
    {'cropName': 'Maize',       'state': 'Maharashtra', 'district': 'Pune',       'price': '\u20b92,050/Quintal', 'trend': false, 'lastUpdated': 'Updated Today'},
    {'cropName': 'Tomato',      'state': 'Maharashtra', 'district': 'Pune',       'price': '\u20b91,400/Quintal', 'trend': true,  'lastUpdated': 'Updated Today'},
  ];

  @override
  Widget build(BuildContext context) {
    final statesList = _availableStates();
    final districts = _districtsForState(_selectedState);
    final lowerState = _selectedState.trim().toLowerCase();
    final selectedDistKey = _selectedDistrict?.trim().toLowerCase();
    final effectiveDistrict = selectedDistKey == null
        ? null
        : districts.firstWhere(
            (d) => d.toLowerCase() == selectedDistKey,
            orElse: () => _selectedDistrict!,
          );
    final queryLower = _searchQuery.trim().toLowerCase();

    // Collect live items from AdminService matching State and City/District
    final adminItems = _adminService.marketPrices.where((item) {
      final matchesState = item.state.trim().toLowerCase() == lowerState;
      final matchesDist = effectiveDistrict == null ||
          item.district.trim().toLowerCase() == effectiveDistrict.toLowerCase() ||
          item.mandiName.trim().toLowerCase().contains(effectiveDistrict.toLowerCase());
      final matchesQuery = queryLower.isEmpty ||
          item.cropName.toLowerCase().contains(queryLower) ||
          item.mandiName.toLowerCase().contains(queryLower) ||
          item.district.toLowerCase().contains(queryLower);
      return matchesState && matchesDist && matchesQuery;
    }).map((item) => {
      'cropName': item.cropName,
      'district': '${item.mandiName} (${item.district}, ${item.state})',
      'rawDistrict': item.district.trim().toLowerCase(),
      'price': '₹${item.currentPrice.toStringAsFixed(0)}/${item.unit}',
      'trend': item.isUp,
      'lastUpdated': 'Govt Verified • Live',
      'isGovtVerified': true,
    }).toList();

    final seenKeys = adminItems
        .map((e) => '${(e['cropName'] as String).toLowerCase()}|${e['rawDistrict']}')
        .toSet();

    final fallbackItems = _db.where((e) {
      final matchesState = (e['state'] as String).toLowerCase() == lowerState;
      final dLower = (e['district'] as String).toLowerCase();
      final matchesDist = effectiveDistrict == null ||
          dLower == effectiveDistrict.toLowerCase();
      final matchesQuery = queryLower.isEmpty ||
          (e['cropName'] as String).toLowerCase().contains(queryLower) ||
          dLower.contains(queryLower);
      final notDuplicated = !seenKeys.contains('${(e['cropName'] as String).toLowerCase()}|$dLower');
      return matchesState && matchesDist && matchesQuery && notDuplicated;
    }).toList();

    final filtered = [...adminItems, ...fallbackItems];

    return Scaffold(
      backgroundColor: _kCream,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(TranslationService.tr('apmc_mandi_prices'),
            style: const TextStyle(color: _kDarkGreen, fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          PopupMenuButton<String>(
            onSelected: (val) {
              setState(() {
                _userChangedState = true;
                _userChangedDistrict = true;
                _selectedState = val;
                _selectedDistrict = null;
                _searchQuery = '';
              });
            },
            itemBuilder: (_) => statesList
                .map((s) => PopupMenuItem<String>(
                      value: s,
                      child: Row(
                        children: [
                          Icon(
                            s.toLowerCase() == lowerState ? Icons.check_circle : Icons.location_on_outlined,
                            size: 16,
                            color: _kGreen,
                          ),
                          const SizedBox(width: 8),
                          Text(s, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ))
                .toList(),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: _kLightGreen, borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _kGreen.withValues(alpha: 0.3))),
              child: Row(children: [
                const Icon(Icons.location_on, size: 14, color: _kGreen),
                const SizedBox(width: 4),
                Text(_selectedState, style: const TextStyle(fontSize: 12, color: _kDarkGreen, fontWeight: FontWeight.w600)),
                const SizedBox(width: 2),
                const Icon(Icons.arrow_drop_down, size: 16, color: _kDarkGreen),
              ]),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: effectiveDistrict != null && districts.contains(effectiveDistrict)
                        ? effectiveDistrict
                        : _allCitiesValue,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down, color: _kGreen),
                    items: [
                      DropdownMenuItem<String>(
                        value: _allCitiesValue,
                        child: Row(children: [
                          const Icon(Icons.map_outlined, size: 16, color: _kGreen),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${TranslationService.tr('all_cities_districts')} ($_selectedState)',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ]),
                      ),
                      ...districts.map((d) => DropdownMenuItem<String>(
                            value: d,
                            child: Row(children: [
                              const Icon(Icons.location_on_outlined, size: 16, color: _kGreen),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  d,
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ]),
                          )),
                    ],
                    onChanged: (v) => setState(() {
                      _userChangedDistrict = true;
                      _selectedDistrict = (v == null || v == _allCitiesValue) ? null : v;
                      _searchQuery = '';
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: effectiveDistrict != null
                      ? '${TranslationService.tr('search_crops_in')} $effectiveDistrict\u2026'
                      : '${TranslationService.tr('search_crops_in')} $_selectedState\u2026',
                  prefixIcon: const Icon(Icons.search, color: _kGreen, size: 20),
                  filled: true, fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: const BoxDecoration(color: _kLightGreen, shape: BoxShape.circle),
                          child: const Icon(Icons.store, size: 52, color: _kGreen),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          effectiveDistrict != null
                              ? 'No mandi rates found for $effectiveDistrict, $_selectedState yet.'
                              : 'No mandi rates found for $_selectedState yet.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, color: Colors.black54, height: 1.5),
                        ),
                        const SizedBox(height: 10),
                        Text('Prices sourced from official Government APMC portals.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
                      ]),
                    ),
                  )
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Expanded(
                          child: Text(
                            effectiveDistrict != null
                                ? '$effectiveDistrict APMC Mandi'
                                : '$_selectedState APMC Mandis',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _kDarkGreen),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${filtered.length} ${TranslationService.tr('crops_count')}',
                            style: const TextStyle(color: Colors.black45, fontSize: 13)),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) => _cropCard(filtered[i]),
                      ),
                    ),
                  ]),
          ),
        ],
      ),
    );
  }

  Widget _cropCard(Map<String, dynamic> item) {
    final isUp = item['trend'] as bool;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: _kLightGreen, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.grass, size: 18, color: _kGreen),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(item['cropName'] as String,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kDarkGreen),
                    overflow: TextOverflow.ellipsis),
              ),
              if (item['isGovtVerified'] == true) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF93C5FD)),
                  ),
                  child: const Text(
                    'Govt Verified',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          Row(children: [
            Text(item['price'] as String, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isUp ? _kGreen.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(isUp ? Icons.arrow_upward : Icons.arrow_downward,
                  color: isUp ? _kGreen : Colors.redAccent, size: 14),
            ),
          ]),
        ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(
            child: Row(children: [
              const Icon(Icons.location_on_outlined, size: 13, color: Colors.black45), const SizedBox(width: 3),
              Expanded(
                child: Text(
                  item['district'] as String,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Row(children: [
            const Icon(Icons.access_time, size: 12, color: Colors.black38), const SizedBox(width: 3),
            Text(item['lastUpdated'] as String, style: const TextStyle(fontSize: 11, color: Colors.black38)),
          ]),
        ]),
      ]),
    );
  }
}
