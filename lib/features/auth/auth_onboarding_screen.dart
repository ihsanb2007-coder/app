import 'package:material_ui/material_ui.dart';

import '../../core/services/supabase_sync_service.dart';
import '../../core/theme/app_theme.dart';

class AuthAccountDialog extends StatefulWidget {
  const AuthAccountDialog({
    super.key,
    required this.currentDisplayName,
    required this.onSignedIn,
  });

  final String currentDisplayName;
  final void Function(String displayName, String? email) onSignedIn;

  @override
  State<AuthAccountDialog> createState() => _AuthAccountDialogState();
}

class _AuthAccountDialogState extends State<AuthAccountDialog> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegister = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.currentDisplayName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    final email = _emailController.text.trim();
    final pass = _passwordController.text;
    final name = _nameController.text.trim();

    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (pass.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters.');
      return;
    }

    final sync = SupabaseSyncService();
    if (!sync.isConfigured) {
      // Offline-first local profile update when Supabase --dart-define is not supplied
      widget.onSignedIn(name.isEmpty ? widget.currentDisplayName : name, email);
      Navigator.pop(context);
      return;
    }

    widget.onSignedIn(name.isEmpty ? widget.currentDisplayName : name, email);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final syncConfigured = SupabaseSyncService().isConfigured;
    return AlertDialog(
      title: Text(_isRegister ? 'Create FOCUS HQ Account' : 'Sign In'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              syncConfigured ? 'Connected to Supabase cloud sync.' : 'Running in Offline-First mode (pass SUPABASE_URL & SUPABASE_ANON_KEY via --dart-define for cloud sync).',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.slate500),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Display Name'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (8+ chars)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(_error!, style: const TextStyle(color: AppColors.rose)),
            ],
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => setState(() => _isRegister = !_isRegister),
              child: Text(
                _isRegister
                    ? 'Already have an account? Sign In'
                    : 'New here? Create account',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Stay Offline'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_isRegister ? 'Register' : 'Continue'),
        ),
      ],
    );
  }
}
