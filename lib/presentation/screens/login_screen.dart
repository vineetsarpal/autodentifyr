import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/presentation/bloc/auth/auth_bloc.dart';
import 'package:sign_in_button/sign_in_button.dart';
import 'package:autodentifyr/presentation/widgets/display_sized_asset_image.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) return;
    context.read<AuthBloc>().add(
      _isSignUp
          ? AuthSignUpRequested(email, password)
          : AuthLoginRequested(email, password),
    );
  }

  void _resetPassword() {
    final email = _emailController.text.trim();
    if (email.isEmpty) return _showMessage('Please enter your email first.');
    context.read<AuthBloc>().add(AuthPasswordResetRequested(email));
  }

  void _showMessage(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value:
        Theme.of(context).appBarTheme.systemOverlayStyle ??
        SystemUiOverlayStyle.dark,
    child: Scaffold(
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            _showMessage(state.message);
          } else if (state is AuthPasswordResetEmailSent) {
            _showMessage('Password reset email sent. Check your inbox.');
          }
        },
        builder: (context, state) => SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _form(context, isLoading: state is AuthLoading),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _form(BuildContext context, {required bool isLoading}) {
    final textTheme = Theme.of(context).textTheme;
    final mutedText = textTheme.bodyMedium?.copyWith(
      color: AppThemeColors.of(context).mutedInk,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: const DisplaySizedAssetImage(
              asset: 'assets/app_icon.png',
              width: 76,
              height: 76,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          // One word, so large text shrinks to fit instead of breaking it.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('AutoDentifyr', style: textTheme.displaySmall),
          ),
        ),
        const SizedBox(height: 4),
        Text('Damage decoded', style: mutedText),
        const SizedBox(height: 32),
        _textField(
          controller: _emailController,
          label: 'Email',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        _textField(
          controller: _passwordController,
          label: 'Password',
          icon: Icons.lock_outline,
          isPassword: true,
        ),
        if (!_isSignUp)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _resetPassword,
              child: const Text('Forgot password?'),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: isLoading ? null : _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(64, 54)),
          child: isLoading
              ? const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 3),
                )
              : Text(_isSignUp ? 'Create account' : 'Sign in'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _isSignUp = !_isSignUp),
          child: Text(
            _isSignUp
                ? 'Already have an account? Sign in'
                : 'New here? Create an account',
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('or', style: mutedText),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        SignInButton(
          Buttons.google,
          text: 'Continue with Google',
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: Theme.of(context).colorScheme.outline),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          onPressed: () {
            if (isLoading) return;
            context.read<AuthBloc>().add(AuthGoogleSignInRequested());
          },
        ),
      ],
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    TextInputType? keyboardType,
  }) => TextField(
    controller: controller,
    obscureText: isPassword,
    keyboardType: keyboardType,
    decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
  );
}
