import 'package:flutter/material.dart';

import 'widgets/current_user_summary.dart';
import 'widgets/logout_button.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const String title = 'Gift Card Service';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(title), actions: const [LogoutButton()]),
      body: const Center(child: CurrentUserSummary()),
    );
  }
}
