import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_token_storage.dart';
import '../../../main.dart';
import '../../setup/presentation/setup_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onToggle});

  final VoidCallback onToggle;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _register() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await ApiClient.instance.dio.post(
        '/auth/register',
        data: {
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
          'name': _nameController.text.trim(),
        },
      );

      final token = res.data['token'] as String?;
      if (token == null) {
        throw Exception('Token topilmadi');
      }

      await AuthTokenStorage.instance.saveToken(token);

      // Clear profile_complete so SetupScreen is shown
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('profile_complete', false);

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SetupScreen()),
        (route) => false,
      );
    } on DioException catch (e) {
      setState(() {
        _error = e.response?.data['message']?.toString() ??
            'Ro\'yxatdan o\'tishda xatolik yuz berdi';
      });
    } catch (e) {
      setState(() {
        _error = 'Kutilmagan xatolik: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('register-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Ism',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Parol',
          ),
        ),
        const SizedBox(height: 12),
        if (_error != null)
          Text(
            _error!,
            style: const TextStyle(color: Colors.redAccent),
          ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _loading ? null : _register,
          child: _loading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Ro\'yxatdan o\'tish'),
        ),
        TextButton(
          onPressed: _loading ? null : widget.onToggle,
          child: const Text('Mavjud akkauntingiz bormi? Kirish'),
        ),
      ],
    );
  }
}


