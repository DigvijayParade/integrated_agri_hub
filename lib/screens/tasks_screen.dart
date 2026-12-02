import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/translation_service.dart';
import 'task_detail_screen.dart';

class TasksScreen extends StatefulWidget {
  final List<String> completedTasks;
  final List<String> pendingTasks;
  final String farmerId;
  final String farmerName;
  final String farmerEmail;
  final String farmerState;
  final String farmerDistrict;
  final List<String> registeredCrops;

  const TasksScreen({
    super.key,
    required this.completedTasks,
    required this.pendingTasks,
    required this.farmerId,
    required this.farmerName,
    required this.farmerEmail,
    required this.farmerState,
    required this.farmerDistrict,
    required this.registeredCrops,
  });

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  // Simple, realistic daily farm chores localized per selected language
  List<Map<String, dynamic>> get _localizedFallbackTasks {
    final lang = TranslationService().currentLanguageCode;
    if (lang == 'mr') {
      return [
        {
          'id': 'task_feed_cattle_01',
          'title': 'गायी-गुरांना चारा देणे',
          'desc': 'तुमच्या गायी किंवा जनावरांना हिरवा चारा, सुका चारा किंवा पशुखाद्य देत असल्याचा स्पष्ट फोटो काढून अपलोड करा.',
          'reward': 50,
          'videoId': 'PcZdIYXwrJU',
        },
        {
          'id': 'task_water_crop_01',
          'title': 'पिकांना पाणी देणे',
          'desc': 'तुमच्या भाजीपाला, फळबाग किंवा पिकांना पाणी देत असतानाचा किंवा ठिबक/पाट सिंचनाचा फोटो अपलोड करा.',
          'reward': 50,
          'videoId': 'bHRRdV5Pi9o',
        },
        {
          'id': 'task_crop_inspect_01',
          'title': 'दररोजची पीक पाहणी',
          'desc': 'सकाळच्या फेरीत पिकांची पाने, फुले किंवा पिकांची स्थिती तपासत असल्याचा जवळून फोटो घ्या.',
          'reward': 40,
          'videoId': 'SRIiH6l43NU',
        },
        {
          'id': 'task_shed_clean_01',
          'title': 'गोठा स्वच्छता',
          'desc': 'स्वच्छ केलेल्या गोठ्याचा किंवा दुभत्या जनावरांच्या व्यवस्थित निवाऱ्याचा फोटो काढा.',
          'reward': 50,
          'videoId': 'gf0NMqYiYGc',
        },
        {
          'id': 'task_organic_manure_01',
          'title': 'शेणखत / कंपोस्ट देणे',
          'desc': 'पिकांच्या मुळाशी शेणखत, गांडूळ खत किंवा आच्छादन (मल्च) टाकत असल्याचा फोटो अपलोड करा.',
          'reward': 60,
          'videoId': 'JSXc6rX6_64',
        },
      ];
    } else if (lang == 'hi') {
      return [
        {
          'id': 'task_feed_cattle_01',
          'title': 'गाय-भैंसों को चारा खिलाना',
          'desc': 'अपनी गायों या पशुओं को हरा चारा, सूखा चारा या पशु आहार खिलाते हुए स्पष्ट फोटो लें और अपलोड करें।',
          'reward': 50,
          'videoId': 'PcZdIYXwrJU',
        },
        {
          'id': 'task_water_crop_01',
          'title': 'फसलों को पानी देना',
          'desc': 'अपनी सब्जी, फलदार पेड़ों या फसल को पानी देते हुए या ड्रिप सिंचाई जांचते हुए फोटो अपलोड करें।',
          'reward': 50,
          'videoId': 'bHRRdV5Pi9o',
        },
        {
          'id': 'task_crop_inspect_01',
          'title': 'दैनिक खेत निरीक्षण',
          'desc': 'सुबह के दौरे में फसल की पत्तियों, फूलों या खेत की सेहत की जांच करते हुए पास से फोटो लें।',
          'reward': 40,
          'videoId': 'SRIiH6l43NU',
        },
        {
          'id': 'task_shed_clean_01',
          'title': 'पशुशाला (गोठा) की सफाई',
          'desc': 'साफ की गई पशुशाला या डेयरी पशुओं के स्वच्छ आश्रय का फोटो लें।',
          'reward': 50,
          'videoId': 'gf0NMqYiYGc',
        },
        {
          'id': 'task_organic_manure_01',
          'title': 'जैविक खाद / कम्पोस्ट डालना',
          'desc': 'फसल की जड़ों के पास गोबर की खाद, वर्मीकम्पोस्ट या मल्च डालते हुए फोटो अपलोड करें।',
          'reward': 60,
          'videoId': 'JSXc6rX6_64',
        },
      ];
    }
    return [
      {
        'id': 'task_feed_cattle_01',
        'title': 'Feeding Cattle',
        'desc': 'Take a clear photo feeding fresh green grass, dry fodder, or cattle feed to your cows or livestock.',
        'reward': 50,
        'videoId': 'PcZdIYXwrJU',
      },
      {
        'id': 'task_water_crop_01',
        'title': 'Watering Crops',
        'desc': 'Upload a photo watering your vegetable patch, fruit trees, or checking drip/furrow irrigation.',
        'reward': 50,
        'videoId': 'bHRRdV5Pi9o',
      },
      {
        'id': 'task_crop_inspect_01',
        'title': 'Daily Field Round',
        'desc': 'Take a close-up photo inspecting crop leaves, flowering, or field health during your morning round.',
        'reward': 40,
        'videoId': 'SRIiH6l43NU',
      },
      {
        'id': 'task_shed_clean_01',
        'title': 'Cattle Shed Cleaning',
        'desc': 'Take a photo showing your cleaned cattle shed or well-maintained dairy animal shelter.',
        'reward': 50,
        'videoId': 'gf0NMqYiYGc',
      },
      {
        'id': 'task_organic_manure_01',
        'title': 'Applying Organic Manure',
        'desc': 'Snap a photo adding cow-dung manure, vermicompost, or mulch around your crop roots.',
        'reward': 60,
        'videoId': 'JSXc6rX6_64',
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TranslationService(),
      builder: (context, _) {
        final lang = TranslationService().currentLanguageCode;
        return SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.assignment, color: Color(0xFF4A7C59), size: 28),
                    const SizedBox(width: 12),
                    Text(TranslationService.tr('daily_task'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF2A5934))),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('tasks').where('active', isEqualTo: true).snapshots(),
                  builder: (context, snapshot) {
                    List<Map<String, dynamic>> allTasks = [];
                    bool fromFirestore = false;

                    if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                      fromFirestore = true;
                      allTasks = snapshot.data!.docs.map((d) {
                        final data = Map<String, dynamic>.from(d.data() as Map<String, dynamic>);
                        data['id'] = d.id;
                        data['reward'] = data['coinsReward'] ?? 0;
                        data['title'] = data['title_$lang'] ?? data['title'] ?? '';
                        data['desc'] = data['description_$lang'] ?? data['description'] ?? '';
                        final rawVid = (data['videoId'] ?? '').toString().trim();
                        data['videoId'] = rawVid.isNotEmpty ? rawVid : 'PcZdIYXwrJU';
                        return data;
                      }).toList();
                    } else {
                      allTasks = _localizedFallbackTasks;
                    }

                    // Determine "Task of the Day" using date math to cycle through available tasks
                    final dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
                    final taskIndex = dayOfYear % allTasks.length;
                    final rawTask = allTasks[taskIndex];

                    final isCompleted = widget.completedTasks.contains(rawTask['id']);
                    final isPending = widget.pendingTasks.contains(rawTask['id']);

                    if (fromFirestore && lang != 'en') {
                      final rawTitle = rawTask['title'].toString();
                      final rawDesc = rawTask['desc'].toString();
                      final cachedTitle = TranslationService.getCachedDynamic(rawTitle);
                      final cachedDesc = TranslationService.getCachedDynamic(rawDesc);
                      final initialTranslated = (cachedTitle != null || cachedDesc != null)
                          ? [cachedTitle ?? rawTitle, cachedDesc ?? rawDesc]
                          : null;
                      return FutureBuilder<List<String>>(
                        initialData: initialTranslated,
                        future: Future.wait([
                          TranslationService.translateDynamic(rawTitle),
                          TranslationService.translateDynamic(rawDesc),
                        ]),
                        builder: (context, trSnap) {
                          final task = Map<String, dynamic>.from(rawTask);
                          if (trSnap.hasData) {
                            task['title'] = trSnap.data![0];
                            task['desc'] = trSnap.data![1];
                          }
                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                _buildTaskCard(task, isCompleted, isPending),
                              ],
                            ),
                          );
                        },
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          _buildTaskCard(rawTask, isCompleted, isPending),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task, bool isCompleted, bool isPending) {
    return GestureDetector(
      onTap: () {
        final crop = widget.registeredCrops.isNotEmpty ? widget.registeredCrops.first : 'General';
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TaskDetailScreen(
              task: task,
              isCompleted: isCompleted,
              isPending: isPending,
              farmerId: widget.farmerId,
              farmerName: widget.farmerName,
              farmerEmail: widget.farmerEmail,
              farmerState: widget.farmerState,
              farmerDistrict: widget.farmerDistrict,
              crop: crop,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white, 
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatusBadge(isCompleted, isPending),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFD4AF37).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Text('🪙', style: TextStyle(fontSize: 12)), const SizedBox(width: 4),
                      Text('+${task['reward']} ${TranslationService.tr('coins')}', style: const TextStyle(fontSize: 11, color: Color(0xFFB8860B), fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(task['title'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2A5934))),
            const SizedBox(height: 6),
            Text(task['desc'], style: const TextStyle(fontSize: 14, color: Colors.black87), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  final crop = widget.registeredCrops.isNotEmpty ? widget.registeredCrops.first : 'General';
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TaskDetailScreen(
                        task: task,
                        isCompleted: isCompleted,
                        isPending: isPending,
                        farmerId: widget.farmerId,
                        farmerName: widget.farmerName,
                        farmerEmail: widget.farmerEmail,
                        farmerState: widget.farmerState,
                        farmerDistrict: widget.farmerDistrict,
                        crop: crop,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A7C59),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.play_circle_fill, color: Colors.white),
                label: Text(
                  TranslationService.tr('watch_tutorial'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isCompleted, bool isPending) {
    if (isCompleted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
        child: Text(TranslationService.tr('verified'), style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
      );
    } else if (isPending) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
        child: Text(TranslationService.tr('under_review'), style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
        child: Text(TranslationService.tr('available'), style: const TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.bold)),
      );
    }
  }
}
