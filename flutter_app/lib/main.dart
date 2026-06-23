import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'providers/providers.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/otp_screen.dart';
import 'screens/auth/signin_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/cart/cart_screen.dart';
import 'screens/order/order_screen.dart';
import 'screens/tracking/tracking_screen.dart';
import 'screens/chat/chat_screen.dart';
import 'screens/chat/conversations_screen.dart';
import 'screens/home/commandes_tab.dart';
import 'screens/profile/addresses_screen.dart';
import 'screens/profile/notifications_screen.dart';
import 'screens/profile/payment_methods_screen.dart';
import 'screens/profile/referral_screen.dart';
import 'screens/profile/help_support_screen.dart';
import 'models/models.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GazLivraisonApp());
}

class GazLivraisonApp extends StatelessWidget {
  const GazLivraisonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => LocationProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => StationProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => ConversationsProvider()),
      ],
      child: MaterialApp(
        title: 'GazExpress',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFF6B35),
            primary: const Color(0xFFFF6B35),
            secondary: const Color(0xFF1A1A2E),
          ),
          textTheme: GoogleFonts.poppinsTextTheme(),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B35),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.grey.shade100,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFF6B35), width: 1.5),
            ),
          ),
        ),
        initialRoute: '/splash',
        // Routes statiques (sans arguments)
        routes: {
          '/splash': (_) => const SplashScreen(),
          '/login': (_) => const LoginScreen(),
          '/signin': (_) => const SignInScreen(),
          '/signup': (_) => const SignUpScreen(),
          '/home': (_) => const HomeScreen(),
          '/cart': (_) => const CartScreen(),
          '/order-history': (_) => const CommandesTab(),
          '/addresses': (_) => const AddressesScreen(),
          '/payments': (_) => const PaymentMethodsScreen(),
          '/notifications': (_) => const NotificationsScreen(),
          '/referral': (_) => const ReferralScreen(),
          '/support': (_) => const HelpSupportScreen(),
          '/conversations': (_) => const ConversationsScreen(),
        },
        // Routes dynamiques (avec arguments)
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/order':
              final product = settings.arguments as ProductModel;
              return MaterialPageRoute(
                builder: (_) => OrderScreen(product: product),
              );
            case '/tracking':
              final commandeId = settings.arguments as String;
              return MaterialPageRoute(
                builder: (_) => TrackingScreen(commandeId: commandeId),
              );
            case '/chat':
              final arguments = settings.arguments;
              final commandeId = arguments is Map
                  ? arguments['commandeId'] as String
                  : arguments as String;
              final contactName = arguments is Map
                  ? arguments['contactName'] as String?
                  : null;
              return MaterialPageRoute(
                builder: (_) => ChatScreen(
                  commandeId: commandeId,
                  contactName: contactName,
                ),
              );
            case '/otp':
              final arguments = settings.arguments as Map;
              return MaterialPageRoute(
                builder: (_) => OtpScreen(
                  telephone: arguments['telephone'] as String,
                  nom: arguments['nom'] as String?,
                  isSignup: arguments['isSignup'] as bool,
                ),
              );
            default:
              return MaterialPageRoute(
                builder: (_) => const Scaffold(
                  body: Center(child: Text('Page introuvable')),
                ),
              );
          }
        },
      ),
    );
  }
}
