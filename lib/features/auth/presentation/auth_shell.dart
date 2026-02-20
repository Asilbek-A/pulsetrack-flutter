import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'register_screen.dart';

class AuthShell extends StatefulWidget {
  const AuthShell({super.key});

  @override
  State<AuthShell> createState() => _AuthShellState();
}

class _AuthShellState extends State<AuthShell> {
  bool _isLogin = true;

  void _toggle() {
    setState(() {
      _isLogin = !_isLogin;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              const Text(
                'PulseTrack',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isLogin
                    ? 'Profileingizga kiring va ma\'lumotlaringizni kuzating'
                    : 'Yangi profil yarating va kuzatishni boshlang',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _isLogin
                      ? LoginScreen(onToggle: _toggle, key: const ValueKey('login'))
                      : RegisterScreen(
                          onToggle: _toggle,
                          key: const ValueKey('register'),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


