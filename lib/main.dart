import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';
import 'core/config/theme.dart';
import 'flutter_gen/app_localizations.dart';

// Core Screens
import 'core/screens/auth_check_screen.dart';
import 'core/screens/notifications_screen.dart';

// Feature Modules (using barrel files)
import 'features/auth/auth_exports.dart';
import 'features/orders/orders_exports.dart';
import 'features/businesses/businesses_exports.dart';
import 'features/chat/chat_exports.dart';
import 'features/settings/settings_exports.dart';
import 'features/subscription/subscription_exports.dart';


// GlobalKey para navegación desde notificaciones
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Handler para mensajes en background (debe estar fuera de cualquier clase)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print('[MSG] Mensaje recibido en background: ${message.notification?.title}');
  print('   Data: ${message.data}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    print('[WARN] Firebase no configurado: \$e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DeviceProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => OrdersProvider()),
        ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
      ],
      child: MaterialApp(
        title: 'Focus',
        debugShowCheckedModeBanner: false,
        theme: cetamTheme(),
        navigatorKey: navigatorKey, // Para navegación desde notificaciones

        // Configuración de localizaciones
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('es', ''), // Español
          Locale('en', ''), // English
        ],

        home: const AuthCheckScreen(),
        routes: {
          '/login': (context) => const LoginScreenCetam(),
          '/register': (context) => const RegisterScreenCetam(),
          '/login-google': (context) => const LoginScreen(),
          '/device-change': (context) => const DeviceChangeScreen(),
          '/home': (context) => const HomeScreen(),
          '/scan-qr': (context) => const ScanQrScreen(),
          '/order-detail': (context) => const OrderDetailScreen(),
          '/settings': (context) => const SettingsScreen(),
          '/all-businesses': (context) => const AllBusinessesScreen(),
          '/map': (context) => const MapScreen(),
          '/nearby-businesses': (context) => const NearbyBusinessesScreen(),
          '/notifications': (context) => const NotificationsScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/premium': (context) => const PremiumScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/chat') {
            final args = settings.arguments as Map<String, dynamic>;
            final order = args['order'] as Order;
            return MaterialPageRoute(
              builder: (context) => ChatScreen(order: order),
            );
          }
          return null;
        },
      ),
    );
  }
}
