import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'system/providers/auth_provider.dart';
import 'system/providers/shipment_provider.dart';
import 'system/providers/home_provider.dart';
import 'system/providers/theme_provider.dart';
import 'system/providers/notification_provider.dart';
import 'system/providers/settings_provider.dart';
import 'system/theme/app_theme.dart';

import 'shared/views/login_view.dart';
import 'customer/views/home_view.dart';
import 'staff/views/staff_dashboard_view.dart';
import 'customer/views/shipment_details_view.dart';
import 'staff/views/manifest_details_view.dart';
import 'customer/views/notifications_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authProvider = AuthProvider();
  await authProvider.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => ShipmentProvider()),
        ChangeNotifierProvider(create: (_) => HomeProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: const LS2App(),
    ),
  );
}

class LS2App extends StatelessWidget {
  const LS2App({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'LS2 Logistics',
      debugShowCheckedModeBanner: false,
      theme: themeProvider.currentThemeIndex == 0
          ? AppTheme.lightTheme
          : AppTheme.walletStyleTheme,
      // Supporting RTL for Kurdish
      localizationsDelegates: const [
        CountryLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
        Locale('ku', ''), // Kurdish
      ],
      routes: {
        '/notifications': (context) => const NotificationsView(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/shipmentDetails') {
          final args = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (context) =>
                ShipmentDetailsView(shipmentId: args['shipmentId']),
          );
        }
        if (settings.name == '/manifestDetails') {
          final args = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (context) =>
                ManifestDetailsView(manifestId: args['manifestId']),
          );
        }
        return null;
      },
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (!auth.isAuthenticated) {
            return const LoginView();
          }

          if (auth.user?.userType == 'user') {
            return const StaffDashboardView();
          }

          return const HomeView();
        },
      ),
    );
  }
}
