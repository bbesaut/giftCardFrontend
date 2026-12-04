import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'features/auth/presentation/cubit/login_cubit.dart';
import 'features/auth/presentation/cubit/session_cubit.dart';
import 'features/auth/presentation/pages/login_page.dart';

class GiftCardApp extends StatelessWidget {
  const GiftCardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SessionCubit>(
      // Provided above MaterialApp (not scoped to a single page, unlike
      // LoginCubit below): HomePage and every later screen reads "who is
      // logged in" from here, so it must outlive the login screen.
      create: (_) => getIt<SessionCubit>(),
      child: MaterialApp(
        title: 'Gift Card Service',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: BlocProvider<LoginCubit>(
          // define the first page shown when app started (blocprovider creates instance of logincubit, and make it available to his childs)
          create: (_) => getIt<LoginCubit>(),
          child: const LoginPage(),
        ),
      ),
    );
  }
}
