import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final error = await context.read<AuthProvider>().login(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) showMsg(context, error, error: true);
    // On success AuthGate switches screens automatically.
  }

  Future<void> _google() async {
    setState(() => _googleLoading = true);
    final error = await context.read<AuthProvider>().loginWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);
    if (error != null) showMsg(context, error, error: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(children: [
              const SizedBox(height: 40),
              const CircleAvatar(
                  radius: 44,
                  backgroundColor: kPrimary,
                  child: Text('PE',
                      style: TextStyle(
                          fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white))),
              const SizedBox(height: 20),
              const Text('Log In',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: kPrimary)),
              const SizedBox(height: 28),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                obscureText: _hide,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
              ),
              const SizedBox(height: 24),
              PrimaryButton(label: 'Log In', onPressed: _submit, loading: _loading),
              const SizedBox(height: 12),
              PrimaryButton(
                  label: 'Continue with Google',
                  outlined: true,
                  loading: _googleLoading,
                  onPressed: _google),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text("Don't have an account?  Register"),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
