import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:translator/translator.dart';
import 'package:integrated_agri_hub/services/tts_service.dart';

enum AppLanguage { english, hindi, marathi }

class TranslationService extends ChangeNotifier {
  static final TranslationService _instance = TranslationService._internal();
  factory TranslationService() => _instance;
  TranslationService._internal();

  AppLanguage _currentLanguage = AppLanguage.english;
  AppLanguage get currentLanguage => _currentLanguage;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString('app_language');
    if (savedLang != null) {
      setLanguage(savedLang, save: false);
    }
  }

  String get currentLanguageCode {
    switch (_currentLanguage) {
      case AppLanguage.hindi:
        return 'hi';
      case AppLanguage.marathi:
        return 'mr';
      case AppLanguage.english:
        return 'en';
    }
  }

  String get currentLanguageName {
    switch (_currentLanguage) {
      case AppLanguage.hindi:
        return 'Hindi (हिंदी)';
      case AppLanguage.marathi:
        return 'Marathi (मराठी)';
      case AppLanguage.english:
        return 'English';
    }
  }

  void setLanguage(String lang, {bool save = true}) async {
    final lower = lang.toLowerCase();
    String ttsLang = "en-US";
    String prefsCode = "en";
    
    if (lower.contains('hindi') || lower.contains('हिंदी') || lower == 'hi') {
      _currentLanguage = AppLanguage.hindi;
      ttsLang = "hi-IN";
      prefsCode = "hi";
    } else if (lower.contains('marathi') || lower.contains('मराठी') || lower == 'mr') {
      _currentLanguage = AppLanguage.marathi;
      ttsLang = "mr-IN";
      prefsCode = "mr";
    } else {
      _currentLanguage = AppLanguage.english;
      ttsLang = "en-US";
      prefsCode = "en";
    }
    
    if (save) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_language', prefsCode);
    }
    
    // Sync TTS Engine
    TtsService().setLanguage(ttsLang);
    
    notifyListeners();
  }

  /// Instant Translation Dictionary for All Screens
  static final Map<String, Map<String, String>> _localizedValues = {
    'app_name': {
      'en': 'KrishiVed',
      'hi': 'कृषिवेद (KrishiVed)',
      'mr': 'कृषिवेद (KrishiVed)',
    },
    'app_tagline': {
      'en': 'Smart Agriculture, Green Rewards & Empowered Farmers',
      'hi': 'स्मार्ट कृषि, हरित पुरस्कार एवं समृद्ध किसान',
      'mr': 'स्मार्ट शेती, ग्रीन कॉइन्स आणि समृद्ध शेतकरी',
    },
    'login': {
      'en': 'Log In',
      'hi': 'लॉग इन करें',
      'mr': 'लॉग इन करा',
    },
    'signup': {
      'en': 'Sign Up',
      'hi': 'साइन अप करें',
      'mr': 'साइन अप करा',
    },
    'create_account': {
      'en': 'Create an Account',
      'hi': 'नया खाता बनाएं',
      'mr': 'नवीन खाते तयार करा',
    },
    'google_signin': {
      'en': 'Continue with Google',
      'hi': 'गूगल से जारी रखें (Google Sign-In)',
      'mr': 'गुगलसह पुढे जा (Google Sign-In)',
    },
    'official_admin_login': {
      'en': 'Govt Officer / Admin Portal',
      'hi': 'शासकीय अधिकारी पोर्टल',
      'mr': 'शासकीय अधिकारी पोर्टल',
    },
    'project_info_title': {
      'en': 'About KrishiVed Initiative',
      'hi': 'कृषिवेद परियोजना की जानकारी',
      'mr': 'कृषिवेद प्रकल्पाची माहिती',
    },
    'project_vision': {
      'en': 'A Unified Digital Public Infrastructure (DPI) empowering Farmers, Agri-Dealers, and Agricultural Officers with AI agronomy, transparent price discovery, and sustainable green rewards.',
      'hi': 'एक एकीकृत डिजिटल पब्लिक इन्फ्रास्ट्रक्चर जो किसानों, कृषि व्यापारियों और अधिकारियों को AI कृषि परामर्श, पारदर्शी मंडी भाव और ग्रीन कॉइन्स से सशक्त बनाता है।',
      'mr': 'एक एकात्मिक डिजिटल पब्लिक इन्फ्रास्ट्रक्चर जे शेतकरी, कृषी व्यावसायिक आणि अधिकाऱ्यांना AI कृषी सल्ला, थेट बाजार भाव आणि ग्रीन कॉइन्सने सक्षम करते.',
    },
    'email': {
      'en': 'Email Address',
      'hi': 'ईमेल पता',
      'mr': 'ईमेल पत्ता',
    },
    'password': {
      'en': 'Password',
      'hi': 'पासवर्ड',
      'mr': 'पासवर्ड',
    },
    'enter_email': {
      'en': 'Enter your email',
      'hi': 'अपना ईमेल दर्ज करें',
      'mr': 'आपला ईमेल टाका',
    },
    'enter_password': {
      'en': 'Enter your password',
      'hi': 'अपना पासवर्ड दर्ज करें',
      'mr': 'आपला पासवर्ड टाका',
    },
    'select_role': {
      'en': 'Select Your Role',
      'hi': 'अपनी भूमिका चुनें',
      'mr': 'आपली भूमिका निवडा',
    },
    'farmer': {
      'en': 'Farmer',
      'hi': 'किसान',
      'mr': 'शेतकरी',
    },
    'shopkeeper': {
      'en': 'Shopkeeper',
      'hi': 'दुकानदार',
      'mr': 'दुकानदार',
    },
    'admin': {
      'en': 'Government Admin',
      'hi': 'शासकीय अधिकारी',
      'mr': 'शासकीय अधिकारी',
    },
    'logout': {
      'en': 'Sign Out',
      'hi': 'लॉग आउट',
      'mr': 'लॉग आउट',
    },
    'welcome_hero_title': {
      'en': 'Your Complete Smart Farming Ecosystem',
      'hi': 'किसान और दुकानदार की हर ज़रूरत, एक ही मंच पर',
      'mr': 'शेतकरी आणि दुकानदारांसाठी संपूर्ण स्मार्ट शेती व्यासपीठ',
    },
    'welcome_hero_subtitle': {
      'en': 'AI Crop Doctor • Live Mandi Prices • Weather Advisories • Agri Supplies & Green Rewards',
      'hi': 'AI फसल डॉक्टर • लाइव मंडी भाव • मौसम सलाह • कृषि सामग्री और ग्रीन कॉइन्स',
      'mr': 'AI पीक डॉक्टर • थेट बाजार भाव • हवामान सल्ला • कृषी साहित्य आणि ग्रीन कॉइन्स',
    },
    'explore_features': {
      'en': 'Explore What You Can Do',
      'hi': 'ऐप की मुख्य सुविधाएं देखें',
      'mr': 'ॲपची प्रमुख वैशिष्ट्ये पहा',
    },
    'feature_ai_doctor': {
      'en': 'AI Crop Doctor',
      'hi': 'AI फसल डॉक्टर',
      'mr': 'AI पीक डॉक्टर',
    },
    'feature_ai_doctor_desc': {
      'en': 'Scan plant leaves to instantly detect diseases, pests and get organic remedy solutions.',
      'hi': 'पौधों की पत्तियों को स्कैन कर तुरंत रोग व कीट पहचानें और जैविक उपचार पाएं।',
      'mr': 'पाने स्कॅन करून त्वरित रोग व किडींचे निदान करा आणि सेंद्रिय उपाय मिळवा.',
    },
    'feature_mandi': {
      'en': 'Live APMC Mandi Rates',
      'hi': 'ताज़ा मंडी भाव (APMC)',
      'mr': 'थेट कृषी बाजार भाव (APMC)',
    },
    'feature_mandi_desc': {
      'en': 'Real-time daily market rates across districts to sell your harvest at the best price.',
      'hi': 'ज़िलावार दैनिक मंडी भाव देखें और अपनी उपज का सही व उच्चतम मूल्य प्राप्त करें।',
      'mr': 'जिल्ह्यानुसार रोजचे बाजार भाव तपासा आणि आपल्या शेतमालाला सर्वोत्तम भाव मिळवा.',
    },
    'feature_weather': {
      'en': 'Weather & Farm Advisories',
      'hi': 'मौसम एवं कृषि परामर्श',
      'mr': 'हवामान आणि शेती सल्ला',
    },
    'feature_weather_desc': {
      'en': 'Hyperlocal forecasts, rain alerts and tailored spraying & irrigation advice.',
      'hi': 'सटीक बारिश का पूर्वानुमान, छिड़काव और सिंचाई के लिए जरूरी मौसम सलाह।',
      'mr': 'अचूक पावसाचा अंदाज, फवारणी आणि सिंचनासाठी आवश्यक हवामान मार्गदर्शन.',
    },
    'feature_network': {
      'en': 'Verified Shopkeepers Network',
      'hi': 'प्रमाणित कृषि दुकानदार',
      'mr': 'नोंदणीकृत कृषी दुकानदार',
    },
    'feature_network_desc': {
      'en': 'Connect directly with trusted local agri-dealers for genuine seeds, fertilizers and tools.',
      'hi': 'खाद, बीज और कृषि उपकरणों के लिए अपने नज़दीकी सत्यापित डीलरों से सीधे जुड़ें।',
      'mr': 'खते, बियाणे आणि अवजारांसाठी जवळच्या विश्वासू विक्रेत्यांशी थेट संपर्क साधा.',
    },
    'feature_coins': {
      'en': 'Green Coins & Rewards',
      'hi': 'ग्रीन कॉइन्स एवं पुरस्कार',
      'mr': 'ग्रीन कॉइन्स आणि बक्षिसे',
    },
    'feature_coins_desc': {
      'en': 'Complete sustainable tasks & daily quizzes to earn Green Coins and redeem discounts.',
      'hi': 'दैनिक क्विज़ और कृषि कार्यों से कॉइन्स कमाएं और विशेष छूट प्राप्त करें।',
      'mr': 'दैनिक प्रश्नमंजुषा व शेती कामांतून कॉइन्स कमवा आणि आकर्षक सवलती मिळवा.',
    },
    'how_it_works': {
      'en': 'How It Works',
      'hi': 'यह कैसे काम करता है?',
      'mr': 'हे कसे कार्य करते?',
    },
    'step1_title': {
      'en': '1. Quick Registration',
      'hi': '1. आसान पंजीकरण',
      'mr': '1. सोपी नोंदणी',
    },
    'step1_desc': {
      'en': 'Sign up as a Farmer or Shopkeeper in under a minute with your details.',
      'hi': 'किसान या दुकानदार के रूप में 1 मिनट में अपना खाता बनाएं।',
      'mr': 'शेतकरी किंवा दुकानदार म्हणून एका मिनिटात आपले खाते तयार करा.',
    },
    'step2_title': {
      'en': '2. Access Smart Tools',
      'hi': '2. स्मार्ट टूल्स का उपयोग',
      'mr': '2. स्मार्ट टूल्सचा वापर',
    },
    'step2_desc': {
      'en': 'Get AI recommendations, track live mandi prices, and check local weather.',
      'hi': 'AI सलाह पाएं, लाइव मंडी भाव ट्रैक करें और मौसम की जानकारी लें।',
      'mr': 'AI सल्ला मिळवा, थेट बाजार भाव तपासा आणि हवामानाची माहिती घ्या.',
    },
    'step3_title': {
      'en': '3. Earn & Grow',
      'hi': '3. कमाएं और समृद्धि पाएं',
      'mr': '3. कमवा आणि समृद्ध व्हा',
    },
    'step3_desc': {
      'en': 'Earn Green Coins, build your farm streak, and maximize your farm revenue.',
      'hi': 'ग्रीन कॉइन्स कमाएं, अपनी स्ट्रीक बनाएं और खेती का मुनाफा बढ़ाएं।',
      'mr': 'ग्रीन कॉइन्स मिळवा, स्ट्रीक कायम ठेवा आणि शेतीतील नफा वाढवा.',
    },
    'get_started': {
      'en': 'Get Started / Register',
      'hi': 'शुरू करें / नया खाता बनाएं',
      'mr': 'सुरु करा / नोंदणी करा',
    },
    'about_app_desc': {
      'en': 'KrishiVed connects farmers, shopkeepers, and agricultural experts into a unified digital platform. From AI-powered crop disease detection to live market prices and Green Coin rewards, we empower every stakeholder in agriculture.',
      'hi': 'कृषिवेद किसानों, दुकानदारों और कृषि विशेषज्ञों को एक मंच पर जोड़ता है। AI फसल रोग पहचान से लेकर लाइव मंडी भाव और ग्रीन कॉइन्स पुरस्कारों तक, हम कृषि के हर पहलू को समृद्ध बनाते हैं।',
      'mr': 'कृषिवेद शेतकरी, दुकानदार आणि कृषी तज्ञांना एकाच मंचावर एकत्र आणते. AI पीक रोग निदानापासून थेट बाजार भाव आणि ग्रीन कॉइन्स बक्षिसांपर्यंत, आम्ही शेतीच्या प्रत्येक टप्प्यावर मदत करतो.',
    },

    // --- Dashboard Tabs & Common Navigation ---
    'dashboard': {
      'en': 'Dashboard',
      'hi': 'डैशबोर्ड',
      'mr': 'डॅशबोर्ड',
    },
    'market_prices': {
      'en': 'APMC Market Prices',
      'hi': 'मंडी भाव (APMC)',
      'mr': 'बाजार भाव (APMC)',
    },
    'tasks': {
      'en': 'Tasks & Rewards',
      'hi': 'कार्य एवं पुरस्कार',
      'mr': 'कार्ये आणि बक्षिसे',
    },
    'education': {
      'en': 'AI Crop Education',
      'hi': 'कृषि शिक्षा एवं वीडियो',
      'mr': 'कृषी शिक्षण आणि व्हिडिओ',
    },
    'quizzes': {
      'en': 'Knowledge Quizzes',
      'hi': 'दैनिक क्विज़',
      'mr': 'दैनिक प्रश्नमंजुषा',
    },

    // --- Farmer Wallet & Stats ---
    'green_coins': {
      'en': 'Green Coins',
      'hi': 'ग्रीन कॉइन्स',
      'mr': 'ग्रीन कॉइन्स',
    },
    'streak': {
      'en': 'Day Streak',
      'hi': 'दैनिक स्ट्रीक',
      'mr': 'दैनिक स्ट्रीक',
    },
    'verified_tasks': {
      'en': 'Verified Tasks',
      'hi': 'सत्यापित कार्य',
      'mr': 'तपासलेली कार्ये',
    },
    'earn_coins': {
      'en': 'Earn 100 Coins',
      'hi': '+100 कॉइन्स जीतें',
      'mr': '+100 कॉइन्स मिळवा',
    },
    'scan_qr_pay': {
      'en': 'Scan QR & Redeem Coins',
      'hi': 'QR स्कैन करें व कॉइन रिडीम करें',
      'mr': 'QR स्कॅन करा आणि नाणी वापरा',
    },

    // --- Profile Modal & Fields ---
    'farmer_profile': {
      'en': 'Farmer Profile',
      'hi': 'किसान प्रोफाइल',
      'mr': 'शेतकरी प्रोफाइल',
    },
    'shopkeeper_profile': {
      'en': 'Shopkeeper Profile',
      'hi': 'दुकानदार प्रोफाइल',
      'mr': 'दुकानदार प्रोफाइल',
    },
    'edit_profile': {
      'en': 'Edit Profile',
      'hi': 'प्रोफाइल संपादित करें',
      'mr': 'माहिती बदला',
    },
    'save_profile': {
      'en': 'Save Changes',
      'hi': 'सुरक्षित करें',
      'mr': 'जतन करा',
    },
    'state': {
      'en': 'State',
      'hi': 'राज्य',
      'mr': 'राज्य',
    },
    'district': {
      'en': 'District',
      'hi': 'ज़िला',
      'mr': 'जिल्हा',
    },
    'farm_size': {
      'en': 'Farm Size (Acres)',
      'hi': 'खेत का आकार (एकड़)',
      'mr': 'शेताचा आकार (एकर)',
    },
    'registered_crops': {
      'en': 'Registered Crops',
      'hi': 'पंजीकृत फसलें',
      'mr': 'नोंदणीकृत पिके',
    },
    'today_lesson': {
      'en': 'Today\'s Lesson',
      'hi': 'आज का पाठ',
      'mr': 'आजचा धडा',
    },
    'listen_audio': {
      'en': 'Listen to Audio Guide',
      'hi': 'ऑडियो मार्गदर्शन सुनें',
      'mr': 'ऑडिओ मार्गदर्शन ऐका',
    },
    'start_quiz': {
      'en': 'Start Today\'s AI Quiz',
      'hi': 'आज की AI क्विज़ शुरू करें',
      'mr': 'आजची AI प्रश्नमंजुषा सुरू करा',
    },
    'hindi_videos': {
      'en': 'Hindi Video Tutorials',
      'hi': 'हिंदी में वीडियो ट्यूटोरियल',
      'mr': 'व्हिडिओ ट्यूटोरियल',
    },

    // --- Shopkeeper ---
    'home': {
      'en': 'Home',
      'hi': 'होम',
      'mr': 'होम',
    },
    'inventory': {
      'en': 'Inventory',
      'hi': 'इन्वेंटरी',
      'mr': 'साठा',
    },
    'ledger': {
      'en': 'Ledger',
      'hi': 'खाता-बही',
      'mr': 'खातेवही',
    },
    'scan': {
      'en': 'Scan',
      'hi': 'स्कैन',
      'mr': 'स्कॅन',
    },
    'today_sales': {
      'en': 'Today\'s Sales',
      'hi': 'आज की बिक्री',
      'mr': 'आजची विक्री',
    },
    'store_name': {
      'en': 'Store Name',
      'hi': 'दुकान का नाम',
      'mr': 'दुकानाचे नाव',
    },
    'shop_address': {
      'en': 'Shop Address',
      'hi': 'दुकान का पता',
      'mr': 'दुकानाचा पत्ता',
    },
    'license_no': {
      'en': 'License No.',
      'hi': 'लाइसेंस नंबर',
      'mr': 'परवाना क्रमांक',
    },
    'coins_received': {
      'en': 'Green Coins Received',
      'hi': 'प्राप्त ग्रीन कॉइन्स',
      'mr': 'प्राप्त ग्रीन कॉइन्स',
    },

    // --- Admin ---
    'admin_dashboard': {
      'en': 'Admin Dashboard',
      'hi': 'प्रशासन डैशबोर्ड',
      'mr': 'प्रशासन डॅशबोर्ड',
    },

    // --- Common Actions ---
    'welcome_back': {
      'en': 'Welcome Back',
      'hi': 'वापसी पर स्वागत है',
      'mr': 'पुन्हा स्वागत आहे',
    },
    'search': {
      'en': 'Search',
      'hi': 'खोजें',
      'mr': 'शोधा',
    },
    'notifications': {
      'en': 'Notifications',
      'hi': 'सूचनाएं',
      'mr': 'सूचना',
    },
    'settings': {
      'en': 'Settings',
      'hi': 'सेटिंग्स',
      'mr': 'सेटिंग्ज',
    },
    'profile': {
      'en': 'Profile',
      'hi': 'प्रोफाइल',
      'mr': 'प्रोफाइल',
    },
    'name': {
      'en': 'Full Name',
      'hi': 'पूरा नाम',
      'mr': 'पूर्ण नाव',
    },
    'phone': {
      'en': 'Phone',
      'hi': 'फोन',
      'mr': 'फोन',
    },
    'language': {
      'en': 'Language',
      'hi': 'भाषा',
      'mr': 'भाषा',
    },
    'total_earnings': {
      'en': 'Total Earnings',
      'hi': 'कुल कमाई',
      'mr': 'एकूण कमाई',
    },
    'add_product': {
      'en': 'Add Product',
      'hi': 'उत्पाद जोड़ें',
      'mr': 'उत्पादन जोडा',
    },
    'quantity': {
      'en': 'Quantity',
      'hi': 'मात्रा',
      'mr': 'प्रमाण',
    },
    'price': {
      'en': 'Price',
      'hi': 'कीमत',
      'mr': 'किंमत',
    },
    'generate_qr': {
      'en': 'Generate QR Code',
      'hi': 'QR कोड बनाएं',
      'mr': 'QR कोड तयार करा',
    },
    'daily_task': {
      'en': 'Daily Task',
      'hi': 'दैनिक कार्य',
      'mr': 'दैनिक कार्य',
    },
    'take_photo_proof': {
      'en': 'Take Photo Proof',
      'hi': 'फोटो प्रमाण लें',
      'mr': 'फोटो पुरावा घ्या',
    },
    'pending_verification': {
      'en': 'Pending Verification',
      'hi': 'सत्यापन लंबित',
      'mr': 'तपासणी प्रलंबित',
    },
    'completed': {
      'en': 'Completed',
      'hi': 'पूर्ण हुआ',
      'mr': 'पूर्ण झाले',
    },
    'verified': {
      'en': 'Verified',
      'hi': 'सत्यापित',
      'mr': 'तपासले',
    },
    'under_review': {
      'en': 'Under Review',
      'hi': 'समीक्षाधीन',
      'mr': 'पुनरावलोकन चालू आहे',
    },
    'available': {
      'en': 'Available',
      'hi': 'उपलब्ध',
      'mr': 'उपलब्ध',
    },
    'watch_tutorial': {
      'en': 'Watch Tutorial',
      'hi': 'ट्यूटोरियल देखें',
      'mr': 'ट्युटोरियल पहा',
    },
    'task_description': {
      'en': 'Task Description',
      'hi': 'कार्य का विवरण',
      'mr': 'कार्याचे वर्णन',
    },
    'integrated_agri_hub': {
      'en': 'KrishiVed',
      'hi': 'कृषिवेद (KrishiVed)',
      'mr': 'कृषिवेद (KrishiVed)',
    },
    'register': {
      'en': 'Register',
      'hi': 'पंजीकरण',
      'mr': 'नोंदणी',
    },
    'choose_account_type': {
      'en': 'Choose your account type to access personalized tools',
      'hi': 'व्यक्तिगत टूल एक्सेस करने के लिए अपना खाता प्रकार चुनें',
      'mr': 'वैयक्तिकृत साधने वापरण्यासाठी तुमचा खाते प्रकार निवडा',
    },
    'most_popular': {
      'en': 'Most Popular',
      'hi': 'सबसे लोकप्रिय',
      'mr': 'सर्वात लोकप्रिय',
    },
    'agri_business': {
      'en': 'Agri Business',
      'hi': 'कृषि व्यवसाय',
      'mr': 'कृषी व्यवसाय',
    },
    'official': {
      'en': 'Official',
      'hi': 'शासकीय',
      'mr': 'अधिकृत',
    },
    'farmer_desc': {
      'en': 'AI Crop Doctor, Live Mandi Prices, Weather & Green Rewards',
      'hi': 'फसल प्रबंधन, लाइव मंडी भाव, AI डॉक्टर और ग्रीन कॉइन्स',
      'mr': 'पीक व्यवस्थापन, थेट बाजार भाव, AI डॉक्टर आणि ग्रीन कॉइन्स',
    },
    'shopkeeper_desc': {
      'en': 'Generate Sales QR, Verify Farmer Proofs & Inventory',
      'hi': 'कृषि दुकान प्रबंधन, डिजिटल QR कोड और त्वरित भुगतान',
      'mr': 'कृषी दुकान व्यवस्थापन, डिजिटल QR कोड आणि त्वरित व्यवहार',
    },
    'admin_desc': {
      'en': 'Govt Agricultural Officer Portal & Policy Controls',
      'hi': 'शासकीय कृषि अधिकारी एवं बाज़ार प्रबंधन',
      'mr': 'शासकीय कृषी अधिकारी आणि बाजार व्यवस्थापन',
    },
    'govt_admin_login': {
      'en': 'Govt Admin Login',
      'hi': 'शासकीय एडमिन लॉगिन',
      'mr': 'शासकीय अधिकारी लॉगिन',
    },
    'official_portal': {
      'en': 'Official Access Portal',
      'hi': 'आधिकारिक प्रवेश पोर्टल',
      'mr': 'अधिकृत प्रवेश पोर्टल',
    },
    'enter_govt_credentials': {
      'en': 'Enter Government Agricultural Officer credentials:',
      'hi': 'शासकीय कृषि अधिकारी क्रेडेंशियल्स दर्ज करें:',
      'mr': 'शासकीय कृषी अधिकारी क्रेडेन्शियल्स प्रविष्ट करा:',
    },
    'officer_id_email': {
      'en': 'Admin Officer ID / Email',
      'hi': 'अधिकारी आईडी / ईमेल',
      'mr': 'अधिकारी आयडी / ईमेल',
    },
    'login_to_portal': {
      'en': 'Login to Portal',
      'hi': 'पोर्टल पर लॉगिन करें',
      'mr': 'पोर्टलवर लॉगिन करा',
    },
    'cancel': {
      'en': 'Cancel',
      'hi': 'रद्द करें',
      'mr': 'रद्द करा',
    },
    'save': {
      'en': 'Save',
      'hi': 'सुरक्षित करें',
      'mr': 'जतन करा',
    },
    'digital_india_initiative': {
      'en': 'KrishiVed • Digital India Initiative',
      'hi': 'कृषिवेद • डिजिटल इंडिया पहल',
      'mr': 'कृषिवेद • डिजिटल इंडिया उपक्रम',
    },
    'good_morning': {
      'en': 'Good Morning',
      'hi': 'शुभ प्रभात',
      'mr': 'शुभ सकाळ',
    },
    'good_afternoon': {
      'en': 'Good Afternoon',
      'hi': 'शुभ दोपहर',
      'mr': 'शुभ दुपार',
    },
    'good_evening': {
      'en': 'Good Evening',
      'hi': 'शुभ संध्या',
      'mr': 'शुभ संध्याकाळ',
    },
    'dont_have_account_register': {
      'en': "Don't have an account? Register Now",
      'hi': 'खाता नहीं है? अभी पंजीकरण करें',
      'mr': 'खाते नाही? आता नोंदणी करा',
    },
    'farmer_registration': {
      'en': 'Farmer Registration',
      'hi': 'किसान पंजीकरण',
      'mr': 'शेतकरी नोंदणी',
    },
    'shopkeeper_registration': {
      'en': 'Shopkeeper Registration',
      'hi': 'दुकानदार पंजीकरण',
      'mr': 'दुकानदार नोंदणी',
    },
    'personal_info': {
      'en': 'Personal Information',
      'hi': 'व्यक्तिगत जानकारी',
      'mr': 'वैयक्तिक माहिती',
    },
    'confirm_password': {
      'en': 'Confirm Password',
      'hi': 'पासवर्ड की पुष्टि करें',
      'mr': 'पासवर्डची पुष्टी करा',
    },
    'farm_location_details': {
      'en': 'Farm Location & Details',
      'hi': 'खेत का स्थान एवं विवरण',
      'mr': 'शेतीचे ठिकाण व तपशील',
    },
    'total_land_size': {
      'en': 'Total Land Size (in Acres)',
      'hi': 'कुल खेत का आकार (एकड़ में)',
      'mr': 'एकूण शेतीचे क्षेत्र (एकर मध्ये)',
    },
    'crops_you_cultivate': {
      'en': 'Crops You Cultivate',
      'hi': 'आपकी उगाई जाने वाली फसलें',
      'mr': 'तुम्ही पिकवणारी पिके',
    },
    'select_crops_desc': {
      'en': 'Select crops grown on your farm (tap to toggle):',
      'hi': 'अपने खेत में उगाई जाने वाली फसलें चुनें:',
      'mr': 'तुमच्या शेतात पिकवली जाणारी पिके निवडा:',
    },
    'complete_farmer_reg': {
      'en': 'Complete Farmer Registration',
      'hi': 'किसान पंजीकरण पूरा करें',
      'mr': 'शेतकरी नोंदणी पूर्ण करा',
    },
    'personal_business_details': {
      'en': 'Personal & Business Details',
      'hi': 'व्यक्तिगत एवं व्यापार विवरण',
      'mr': 'वैयक्तिक व व्यवसाय तपशील',
    },
    'store_owner_name': {
      'en': 'Full Name / Owner Name',
      'hi': 'पूरा नाम / मालिक का नाम',
      'mr': 'पूर्ण नाव / मालकाचे नाव',
    },
    'store_name_label': {
      'en': 'Agri-Shop / Store Name',
      'hi': 'कृषि केंद्र / दुकान का नाम',
      'mr': 'कृषी केंद्र / दुकानाचे नाव',
    },
    'license_no_label': {
      'en': 'Fertilizer/Seed License No.',
      'hi': 'उर्वरक/बीज लाइसेंस नंबर',
      'mr': 'खत/बियाणे परवाना क्रमांक',
    },
    'store_location_details': {
      'en': 'Store Location Details',
      'hi': 'दुकान का स्थान एवं पता',
      'mr': 'दुकानाचा पत्ता व ठिकाण',
    },
    'complete_shop_address': {
      'en': 'Complete Shop Address',
      'hi': 'दुकान का पूरा पता',
      'mr': 'दुकानाचा संपूर्ण पत्ता',
    },
    'security_password': {
      'en': 'Security & Password',
      'hi': 'सुरक्षा एवं पासवर्ड',
      'mr': 'सुरक्षा आणि पासवर्ड',
    },
    'complete_shopkeeper_reg': {
      'en': 'Complete Shopkeeper Registration',
      'hi': 'दुकानदार पंजीकरण पूरा करें',
      'mr': 'दुकानदार नोंदणी पूर्ण करा',
    },
    'market': {
      'en': 'Market',
      'hi': 'मंडी भाव',
      'mr': 'बाजार भाव',
    },
    'history': {
      'en': 'History',
      'hi': 'इतिहास',
      'mr': 'इतिहास',
    },
    'my_qr': {
      'en': 'My QR',
      'hi': 'मेरा QR',
      'mr': 'माझा QR',
    },
    'namaste': {
      'en': 'Namaste,',
      'hi': 'नमस्ते,',
      'mr': 'नमस्ते,',
    },
    'quick_progress': {
      'en': 'Quick Progress',
      'hi': 'त्वरित प्रगति',
      'mr': 'द्रुत प्रगती',
    },
    'today_streak': {
      'en': "Today's Streak",
      'hi': 'दैनिक स्ट्रीक',
      'mr': 'आजची स्ट्रीक',
    },
    'quizzes_done': {
      'en': 'Quizzes Done',
      'hi': 'पूर्ण क्विज़',
      'mr': 'पूर्ण झालेल्या प्रश्नमंजुषा',
    },
    'tasks_pending': {
      'en': 'Tasks Pending',
      'hi': 'लंबित कार्य',
      'mr': 'प्रलंबित कार्ये',
    },
    'real_life_tasks': {
      'en': 'Real-Life Tasks & Rewards',
      'hi': 'दैनिक कृषि कार्य एवं पुरस्कार',
      'mr': 'प्रत्यक्ष शेती कामे आणि बक्षिसे',
    },
    'no_tasks_yet': {
      'en': 'No tasks assigned yet',
      'hi': 'अभी कोई कार्य नहीं सौंपा गया है',
      'mr': 'अद्याप कोणतीही कार्ये नियुक्त केलेली नाहीत',
    },
    'admin_will_assign': {
      'en': 'Admin will assign tasks for your crops soon',
      'hi': 'अधिकारी जल्द ही आपकी फसलों के लिए कार्य सौंपेंगे',
      'mr': 'अधिकारी लवकरच आपल्या पिकांसाठी कार्ये नियुक्त करतील',
    },
    'keep_it_up': {
      'en': 'Keep it up! 🔥',
      'hi': 'जारी रखें! 🔥',
      'mr': 'असेच सुरू ठेवा! 🔥',
    },
    'start_streak': {
      'en': 'Start your streak!',
      'hi': 'अपनी स्ट्रीक शुरू करें!',
      'mr': 'तुमची स्ट्रीक सुरू करा!',
    },
    'complete_to_earn': {
      'en': 'Complete to earn coins',
      'hi': 'कॉइन कमाने के लिए पूरा करें',
      'mr': 'कॉइन्स मिळवण्यासाठी पूर्ण करा',
    },
    'complete_for_rewards': {
      'en': 'Complete for rewards',
      'hi': 'पुरस्कारों के लिए पूरा करें',
      'mr': 'बक्षिसांसाठी पूर्ण करा',
    },
    'buy': {
      'en': 'Buy',
      'hi': 'खरीदें',
      'mr': 'खरेदी करा',
    },
    'discount': {
      'en': 'Discount',
      'hi': 'छूट',
      'mr': 'सवलत',
    },
    'pay': {
      'en': 'Pay',
      'hi': 'भुगतान',
      'mr': 'भरा',
    },
    'coins': {
      'en': 'Coins',
      'hi': 'कॉइन्स',
      'mr': 'कॉइन्स',
    },
    'days': {
      'en': 'Days',
      'hi': 'दिन',
      'mr': 'दिवस',
    },
    'uploading_proof': {
      'en': 'Uploading proof...',
      'hi': 'प्रमाण अपलोड हो रहा है...',
      'mr': 'पुरावा अपलोड होत आहे...',
    },
    'next': {
      'en': 'Next',
      'hi': 'अगला',
      'mr': 'पुढे',
    },
    'quiz_completed': {
      'en': 'Quiz Completed!',
      'hi': 'क्विज़ पूर्ण हुई!',
      'mr': 'प्रश्नमंजुषा पूर्ण झाली!',
    },
    'back_to_education': {
      'en': 'Back to Education',
      'hi': 'शिक्षा अनुभाग पर वापस जाएं',
      'mr': 'शिक्षण विभागाकडे परत जा',
    },
    'generating_ai_quiz': {
      'en': 'Generating AI Quiz',
      'hi': 'AI क्विज़ तैयार की जा रही है',
      'mr': 'AI प्रश्नमंजुषा तयार होत आहे',
    },
    'analyzing_lesson': {
      'en': "Analyzing today's lesson...",
      'hi': 'आज के पाठ का विश्लेषण हो रहा है...',
      'mr': 'आजच्या धड्याचे विश्लेषण सुरू आहे...',
    },
    'not_started': {
      'en': 'Not Started',
      'hi': 'शुरू नहीं हुआ',
      'mr': 'सुरू केलेले नाही',
    },
    'under_admin_review': {
      'en': 'Under Admin Review',
      'hi': 'अधिकारी समीक्षा जारी',
      'mr': 'अधिकारी तपासणी सुरू आहे',
    },
    'verified_approved': {
      'en': 'Verified & Approved',
      'hi': 'सत्यापित एवं स्वीकृत',
      'mr': 'तपासलेले आणि मंजूर',
    },
    'aadhaar_verified': {
      'en': 'Aadhaar Verified',
      'hi': 'आधार सत्यापित',
      'mr': 'आधार पडताळणी पूर्ण',
    },
    'aadhaar_locked_note': {
      'en': 'Name & Phone are Aadhaar-locked. Tap to request OTP re-verification.',
      'hi': 'नाम और फ़ोन आधार से लॉक हैं। OTP पुनः सत्यापन के लिए टैप करें।',
      'mr': 'नाव व फोन आधारशी जोडलेले आहेत. OTP पडताळणीसाठी टॅप करा.',
    },
    'dbt_bank_active': {
      'en': 'DBT Bank Status: Active',
      'hi': 'DBT बैंक स्थिति: सक्रिय',
      'mr': 'DBT बँक स्थिती: सक्रिय',
    },
    'dbt_enabled_desc': {
      'en': 'Direct Benefit Transfers enabled for your account',
      'hi': 'आपके खाते के लिए प्रत्यक्ष लाभ अंतरण (DBT) सक्षम है',
      'mr': 'तुमच्या खात्यासाठी थेट लाभ हस्तांतरण (DBT) सुरू आहे',
    },
    'farm_details': {
      'en': 'Farm Details',
      'hi': 'खेत का विवरण',
      'mr': 'शेतीचा तपशील',
    },
    'primary_district': {
      'en': 'Primary District',
      'hi': 'मुख्य ज़िला',
      'mr': 'मुख्य जिल्हा',
    },
    'farm_size_label': {
      'en': 'Farm Size',
      'hi': 'खेत का आकार',
      'mr': 'शेताचा आकार',
    },
    'acres': {
      'en': 'Acres',
      'hi': 'एकड़',
      'mr': 'एकर',
    },
    'not_specified': {
      'en': 'Not Specified',
      'hi': 'उल्लेखित नहीं',
      'mr': 'नमूद केलेले नाही',
    },
    'green_coins_wallet': {
      'en': 'Green Coins Wallet',
      'hi': 'ग्रीन कॉइन्स वॉलेट',
      'mr': 'ग्रीन कॉइन्स वॉलेट',
    },
    'transaction_history': {
      'en': 'Transaction History',
      'hi': 'लेनदेन इतिहास',
      'mr': 'व्यवहार इतिहास',
    },
    'scan_qr_code': {
      'en': 'Scan QR Code',
      'hi': 'QR कोड स्कैन करें',
      'mr': 'QR कोड स्कॅन करा',
    },
    'scan_shopkeeper_qr_sub': {
      'en': 'Scan shopkeeper QR to transact',
      'hi': 'लेनदेन के लिए दुकानदार का QR स्कैन करें',
      'mr': 'व्यवहारासाठी दुकानदाराचा QR स्कॅन करा',
    },
    'logout_confirm': {
      'en': 'Are you sure you want to log out of KrishiVed?',
      'hi': 'क्या आप वाकई कृषिवेद से लॉग आउट करना चाहते हैं?',
      'mr': 'तुम्हाला खरोखर कृषिवेद मधून लॉग आउट करायचे आहे का?',
    },
    'profile_updated': {
      'en': 'Profile updated successfully!',
      'hi': 'प्रोफ़ाइल सफलतापूर्वक अपडेट की गई!',
      'mr': 'प्रोफाइल यशस्वीरित्या अद्यतनित केली!',
    },
    'aadhaar_reverify_title': {
      'en': 'Aadhaar Re-Verification',
      'hi': 'आधार पुनः सत्यापन',
      'mr': 'आधार पुनर्तपासणी',
    },
    'close': {
      'en': 'Close',
      'hi': 'बंद करें',
      'mr': 'बंद करा',
    },
    'my_qr_code': {
      'en': 'My QR Code',
      'hi': 'मेरा QR कोड',
      'mr': 'माझा QR कोड',
    },
    'active_subsidies': {
      'en': 'Active Subsidies & Discounts',
      'hi': 'सक्रिय सब्सिडी और छूट',
      'mr': 'सक्रिय अनुदान आणि सवलती',
    },
    'apmc_mandi_prices': {
      'en': 'APMC Mandi Prices',
      'hi': 'APMC मंडी भाव',
      'mr': 'APMC बाजार भाव',
    },
    'all_cities_districts': {
      'en': 'All Cities / Districts',
      'hi': 'सभी शहर / ज़िले',
      'mr': 'सर्व शहरे / जिल्हे',
    },
    'search_crops_in': {
      'en': 'Search crops in',
      'hi': 'फसल खोजें:',
      'mr': 'पिके शोधा:',
    },
    'crops_count': {
      'en': 'crops',
      'hi': 'फसलें',
      'mr': 'पिके',
    },
    'market_discounts': {
      'en': 'Market & Discounts',
      'hi': 'मंडी और छूट',
      'mr': 'बाजार आणि सवलती',
    },
    'store_qr_code': {
      'en': 'Store QR Code',
      'hi': 'दुकान का QR कोड',
      'mr': 'दुकानाचा QR कोड',
    },
    'no_transactions_yet': {
      'en': 'No transactions yet.',
      'hi': 'अभी कोई लेनदेन नहीं हुआ है।',
      'mr': 'अद्याप कोणतेही व्यवहार नाहीत.',
    },
    'registered_crops_title': {
      'en': 'Your Registered Crops',
      'hi': 'आपकी पंजीकृत फसलें',
      'mr': 'तुमची नोंदणीकृत पिके',
    },
    'todays_guide': {
      'en': "Today's Guide",
      'hi': 'आज का मार्गदर्शन',
      'mr': 'आजचे मार्गदर्शन',
    },
    'youtube_video': {
      'en': 'YouTube Video',
      'hi': 'यूट्यूब वीडियो',
      'mr': 'यूट्यूब व्हिडिओ',
    },
    'daily_quiz_plus': {
      'en': 'Daily Quiz +100',
      'hi': 'दैनिक क्विज़ +100',
      'mr': 'दैनिक प्रश्नमंजुषा +100',
    },
    'ai_farming_guide': {
      'en': 'AI Farming Guide',
      'hi': 'AI कृषि मार्गदर्शिका',
      'mr': 'AI शेती मार्गदर्शक',
    },
    'video_tutorials': {
      'en': 'Video Tutorials',
      'hi': 'वीडियो ट्यूटोरियल',
      'mr': 'व्हिडिओ ट्युटोरियल',
    },
  };

  static final GoogleTranslator _translator = GoogleTranslator();
  static final Map<String, String> _dynamicCache = {};

  static String? getCachedDynamic(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return clean;
    final langCode = _instance.currentLanguageCode;
    return _dynamicCache['$langCode::$clean'];
  }

  /// Translate a predefined key into the currently selected language
  static String tr(String key) {
    final langCode = _instance.currentLanguageCode;
    final map = _localizedValues[key];
    if (map != null && map.containsKey(langCode)) {
      return map[langCode]!;
    }
    return map?['en'] ?? key;
  }

  /// Dynamically translate server-provided text (such as Admin-published tasks)
  static Future<String> translateDynamic(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return clean;
    final langCode = _instance.currentLanguageCode;
    final cacheKey = '$langCode::$clean';
    if (_dynamicCache.containsKey(cacheKey)) {
      return _dynamicCache[cacheKey]!;
    }
    if (langCode == 'en' && RegExp(r'^[\x00-\x7F]+$').hasMatch(clean)) {
      return clean;
    }
    try {
      final result = await _translator
          .translate(clean, to: langCode)
          .timeout(const Duration(seconds: 4));
      final translated = result.text.trim();
      if (translated.isNotEmpty) {
        _dynamicCache[cacheKey] = translated;
        return translated;
      }
    } catch (_) {}
    return clean;
  }


}

extension StringTranslateExtension on String {
  String get tr => TranslationService.tr(this);
}
