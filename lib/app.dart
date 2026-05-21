import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:spendarc/core/di/injection_container.dart';
import 'package:spendarc/core/services/session_service.dart';
import 'package:spendarc/core/router/router.dart';
import 'package:spendarc/core/theme/app_colors.dart';
import 'package:spendarc/features/transaction/presentation/bloc/transaction_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/budget_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/budget_event.dart';
import 'package:spendarc/features/transaction/presentation/bloc/trend_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/trend_event.dart';

class MyApp extends StatefulWidget {
  final SessionService? sessionService;

  const MyApp({super.key, this.sessionService});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final SessionService _sessionService;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _sessionService = widget.sessionService ?? SessionService();
    _router = AppRouter.createRouter(_sessionService);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SessionService>.value(
          value: _sessionService,
        ),
        BlocProvider<TransactionBloc>(
          create: (_) => sl<TransactionBloc>(),
        ),
        BlocProvider<BudgetBloc>(
          create: (_) => sl<BudgetBloc>()..add(const LoadBudgetLimitEvent('All')),
        ),
        BlocProvider<TrendBloc>(
          create: (_) => sl<TrendBloc>()..add(const SwitchTimeframeEvent('weekly')),
        ),
      ],
      child: MaterialApp.router(
        title: 'SpendArc',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        routerConfig: _router,
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.scaffoldBg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            brightness: Brightness.dark,
            primary: AppColors.primary,
            secondary: AppColors.secondary,
            surface: AppColors.surface,
          ),
          textTheme: const TextTheme(
            titleLarge: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.bold,
            ),
            bodyLarge: TextStyle(fontFamily: 'Inter'),
            bodyMedium: TextStyle(fontFamily: 'Inter'),
          ),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: AppColors.surface,
            elevation: 8,
          ),
        ),
      ),
    );
  }
}
