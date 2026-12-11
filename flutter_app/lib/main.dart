import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/admin_provider.dart';
import 'providers/assessment_provider.dart';
import 'providers/auth_provider.dart';
import 'screens/splash/splash_screen.dart';
import 'services/authentication_service.dart';
import 'services/storage_service.dart';
import 'services/test_bank_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const BehavioralAnalysisApp());
}

class BehavioralAnalysisApp extends StatelessWidget {
  const BehavioralAnalysisApp({super.key});

  @override
  Widget build(BuildContext context) {
    final testBankService = FirestoreTestBankService();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService: FirebaseAuthService()),
        ),
        ChangeNotifierProvider(
          create: (_) => AdminProvider(testBankService: testBankService),
        ),
        ChangeNotifierProvider(
          create: (_) => AssessmentProvider(
            storageService: FirestoreStorageService(),
            testBankService: testBankService,
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
