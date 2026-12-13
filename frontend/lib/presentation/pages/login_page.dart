import 'package:flutter/material.dart';

import '../../data/auth/demo_auth_repository.dart';
import '../widgets/ump_logo.dart';

enum LoginRole { student, professor, generator }

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  LoginRole _selectedRole = LoginRole.student;
  String? _error;

  static final auth = DemoAuthRepository.instance;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final profile = auth.signIn(
      identifier: _emailController.text,
      password: _passwordController.text,
      role: switch (_selectedRole) {
        LoginRole.student => DemoRole.student,
        LoginRole.professor => DemoRole.professor,
        LoginRole.generator => DemoRole.generator,
      },
    );
    if (profile == null) {
      setState(() => _error = 'Identifiants ou rôle incorrect.');
      return;
    }
    setState(() => _error = null);

    final destination = switch (_selectedRole) {
      LoginRole.student => '/dashboard',
      LoginRole.professor => '/professor-dashboard',
      LoginRole.generator => '/generator',
    };
    Navigator.of(context).pushReplacementNamed(destination);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 840) {
            return Row(
              children: [
                Expanded(flex: 11, child: const _BrandPanel()),
                Expanded(flex: 9, child: _buildLoginPanel()),
              ],
            );
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(
                  width: double.infinity,
                  child: _BrandPanel(compact: true),
                ),
                SizedBox(width: double.infinity, child: _buildLoginPanel()),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoginPanel() {
    return _LoginPanel(
      formKey: _formKey,
      emailController: _emailController,
      passwordController: _passwordController,
      selectedRole: _selectedRole,
      onRoleChanged: (role) => setState(() => _selectedRole = role),
      obscurePassword: _obscurePassword,
      onTogglePassword: () =>
          setState(() => _obscurePassword = !_obscurePassword),
      onSubmit: _submit,
      error: _error,
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: 28,
        vertical: compact ? 28 : 40,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          UmpCampusMark(size: compact ? 76 : 92),
          const SizedBox(height: 18),
          const Text(
            'UNIVERSITÉ MOHAMMED PREMIER OUJDA',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: UmpCampusColors.darkBrown,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'DEPUIS 1978',
            style: TextStyle(
              color: UmpCampusColors.accentTeal,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
            ),
          ),
          const SizedBox(height: 30),
          const SizedBox(
            width: 260,
            child: Divider(height: 1, color: UmpCampusColors.cardBorder),
          ),
          const SizedBox(height: 24),
          const Text(
            'Faculté des Sciences Oujda',
            textAlign: TextAlign.center,
            style: TextStyle(color: UmpCampusColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 5),
          const Text(
            'Plateforme académique & emploi du temps',
            textAlign: TextAlign.center,
            style: TextStyle(color: UmpCampusColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _LoginPanel extends StatelessWidget {
  const _LoginPanel({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.selectedRole,
    required this.onRoleChanged,
    required this.obscurePassword,
    required this.onTogglePassword,
    required this.onSubmit,
    required this.error,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final LoginRole selectedRole;
  final ValueChanged<LoginRole> onRoleChanged;
  final bool obscurePassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: UmpCampusColors.darkBrown,
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'ESPACE NUMÉRIQUE',
                  style: TextStyle(
                    color: UmpCampusColors.accentTeal,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Connexion',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Accédez à votre emploi du temps',
                  style: TextStyle(color: Color(0xFFD6C7BE), fontSize: 14),
                ),
                const SizedBox(height: 24),
                SegmentedButton<LoginRole>(
                  segments: const [
                    ButtonSegment(
                      value: LoginRole.student,
                      label: Text('Étudiant'),
                      icon: Icon(Icons.school_outlined),
                    ),
                    ButtonSegment(
                      value: LoginRole.professor,
                      label: Text('Professeur'),
                      icon: Icon(Icons.cast_for_education_outlined),
                    ),
                    ButtonSegment(
                      value: LoginRole.generator,
                      label: Text('Gestionnaire'),
                      icon: Icon(Icons.auto_awesome_outlined),
                    ),
                  ],
                  selected: {selectedRole},
                  onSelectionChanged: (roles) => onRoleChanged(roles.first),
                  style: SegmentedButton.styleFrom(
                    foregroundColor: Colors.white,
                    selectedForegroundColor: Colors.white,
                    selectedBackgroundColor: UmpCampusColors.accentOrange,
                    side: const BorderSide(
                      color: UmpCampusColors.darkBrownBorder,
                    ),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: const TextStyle(color: Colors.redAccent)),
                ],
                const SizedBox(height: 24),
                const _FieldLabel('EMAIL OU IDENTIFIANT'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration(
                    hint: 'vous@ump.ac.ma',
                    prefixIcon: Icons.person_outline,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Veuillez saisir votre email ou identifiant';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                const _FieldLabel('MOT DE PASSE'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration(
                    hint: '••••••••',
                    prefixIcon: Icons.lock_outline,
                    suffixIcon: IconButton(
                      onPressed: onTogglePassword,
                      tooltip: obscurePassword
                          ? 'Afficher le mot de passe'
                          : 'Masquer le mot de passe',
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: const Color(0xFFBBA99E),
                        size: 20,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez saisir votre mot de passe';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 26),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: onSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: UmpCampusColors.accentOrange,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'SE CONNECTER',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9E8A7E), fontSize: 14),
      filled: true,
      fillColor: UmpCampusColors.darkBrownSurface,
      prefixIcon: Icon(prefixIcon, color: const Color(0xFFBBA99E), size: 20),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: UmpCampusColors.darkBrownBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: UmpCampusColors.accentOrange),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFFD6C7BE),
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}
