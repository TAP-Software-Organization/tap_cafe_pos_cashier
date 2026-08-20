import 'package:baytown_admin/providers/auth_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/phone_input_formatter.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneFocusNode = FocusNode();
  final _credentialFocusNode = FocusNode();

  LoginMethod _loginMethod = LoginMethod.pin;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _phoneController.dispose();
    _pinController.dispose();
    _passwordController.dispose();
    _phoneFocusNode.dispose();
    _credentialFocusNode.dispose();
    super.dispose();
  }

  void _switchLoginMethod(LoginMethod method) {
    if (_loginMethod == method) return;
    setState(() {
      _loginMethod = method;
      _obscurePassword = true;
    });
    context.read<AuthProvider>().clearError();
  }

  Future<void> _submit() async {
    final authProvider = context.read<AuthProvider>();

    authProvider.clearError();

    final localDigits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (localDigits.length != TurkmenLocalPhoneFormatter.localDigitsLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter phone number as +993 ## ######')),
      );
      return;
    }

    final credential = _loginMethod == LoginMethod.pin
        ? _pinController.text.trim()
        : _passwordController.text;

    if (credential.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _loginMethod == LoginMethod.pin
                ? 'Enter your PIN'
                : 'Enter your password',
          ),
        ),
      );
      return;
    }

    final phone = normalizeTurkmenPhone(localDigits);
    final success = await authProvider.login(
      phone: phone,
      credential: credential,
      method: _loginMethod,
    );

    if (!mounted) return;

    if (success) {
      // Dashboard bootstraps shift / menu / orders / socket once it mounts.
      return;
    }

    if (authProvider.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(authProvider.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isPinLogin = _loginMethod == LoginMethod.pin;

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    // Placeholder until there is real branding.
                    child: Text(
                      'Лого',
                      style: AppStyle.h3Semibold.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Sign in',
                    style: AppStyle.h3Semibold.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isPinLogin
                        ? 'Enter your phone number and PIN'
                        : 'Enter your phone number and password',
                    style: AppStyle.b2Regular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Center(child: _buildLoginMethodSwitcher()),
                  const SizedBox(height: 24),
                  Text('Phone', style: AppStyle.b2Medium),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneController,
                    focusNode: _phoneFocusNode,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      TurkmenLocalPhoneFormatter(),
                    ],
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => _credentialFocusNode.requestFocus(),
                    decoration: InputDecoration(
                      prefixText: '+993 ',
                      hintText: '## ######',
                      errorText: authProvider.errorMessage,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isPinLogin ? 'PIN' : 'Password',
                    style: AppStyle.b2Medium,
                  ),
                  const SizedBox(height: 8),
                  if (isPinLogin)
                    TextField(
                      controller: _pinController,
                      focusNode: _credentialFocusNode,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(hintText: 'Enter PIN'),
                    )
                  else
                    TextField(
                      controller: _passwordController,
                      focusNode: _credentialFocusNode,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: 'Enter password',
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 32),
                  BistroButton.primary(
                    onPressed: authProvider.isLoading ? () {} : _submit,
                    text: authProvider.isLoading ? 'Signing in...' : 'Sign in',
                    style: AppStyle.b1Semibold,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginMethodSwitcher() {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLoginMethodTab(
            label: 'PIN',
            selected: _loginMethod == LoginMethod.pin,
            onTap: () => _switchLoginMethod(LoginMethod.pin),
          ),
          _buildLoginMethodTab(
            label: 'Password',
            selected: _loginMethod == LoginMethod.password,
            onTap: () => _switchLoginMethod(LoginMethod.password),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginMethodTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 124,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.backgroundDefault : Colors.transparent,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Text(label, style: AppStyle.b1Semibold),
      ),
    );
  }
}
