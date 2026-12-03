import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../widgets/ump_logo.dart';
import 'campus_dashboard_page.dart';

/// Page de connexion inspirée de l'espace numérique UMP (students.ump.ma/login).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _captchaController = TextEditingController();

  bool _obscurePassword = true;
  String _selectedLang = 'FR';
  String _captchaCode = '4377W';

  static const _captchaChars = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _captchaController.dispose();
    super.dispose();
  }

  void _refreshCaptcha() {
    final random = Random();
    setState(() {
      _captchaCode = List.generate(
        5,
        (_) => _captchaChars[random.nextInt(_captchaChars.length)],
      ).join();
      _captchaController.clear();
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const CampusDashboardPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 840;
          if (isWide) {
            return Row(
              children: [
                const Expanded(
                  flex: 11,
                  child: _BrandLeftPanel(),
                ),
                Expanded(
                  flex: 10,
                  child: _LoginRightPanel(
                    formKey: _formKey,
                    emailController: _emailController,
                    passwordController: _passwordController,
                    captchaController: _captchaController,
                    obscurePassword: _obscurePassword,
                    selectedLang: _selectedLang,
                    captchaCode: _captchaCode,
                    onToggleObscure: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    onSelectLang: (lang) =>
                        setState(() => _selectedLang = lang),
                    onRefreshCaptcha: _refreshCaptcha,
                    onSubmit: _submit,
                  ),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(
                  width: double.infinity,
                  child: _BrandLeftPanel(compact: true),
                ),
                _LoginRightPanel(
                  formKey: _formKey,
                  emailController: _emailController,
                  passwordController: _passwordController,
                  captchaController: _captchaController,
                  obscurePassword: _obscurePassword,
                  selectedLang: _selectedLang,
                  captchaCode: _captchaCode,
                  onToggleObscure: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  onSelectLang: (lang) => setState(() => _selectedLang = lang),
                  onRefreshCaptcha: _refreshCaptcha,
                  onSubmit: _submit,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BrandLeftPanel extends StatelessWidget {
  const _BrandLeftPanel({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: 32,
        vertical: compact ? 36 : 48,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          UmpDiamondLogo(size: compact ? 96 : 140),
          const SizedBox(height: 6),
          const Text(
            'ⵜⴰⵙⴷⴰⵡⵉⵜ ⵏ ⵎⵓⵃⴰⵎⵎⴰⴷ ⴰⵎⵣⵡⴰⵔⵓ ⵡⵓⵊⴷⴰ',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: UmpCampusColors.textMuted,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 48, height: 1, color: UmpCampusColors.cardBorder),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'DEPUIS 1978',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.6,
                    color: UmpCampusColors.accentTeal,
                  ),
                ),
              ),
              Container(width: 48, height: 1, color: UmpCampusColors.cardBorder),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'UNIVERSITÉ MOHAMMED PREMIER\nOUJDA',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: UmpCampusColors.goldText,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'جامعة محمد الأول',
            style: TextStyle(
              fontSize: 14,
              color: UmpCampusColors.textMuted,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Plateforme académique, pédagogique et\nadministrative',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: UmpCampusColors.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginRightPanel extends StatelessWidget {
  const _LoginRightPanel({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.captchaController,
    required this.obscurePassword,
    required this.selectedLang,
    required this.captchaCode,
    required this.onToggleObscure,
    required this.onSelectLang,
    required this.onRefreshCaptcha,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController captchaController;
  final bool obscurePassword;
  final String selectedLang;
  final String captchaCode;
  final VoidCallback onToggleObscure;
  final ValueChanged<String> onSelectLang;
  final VoidCallback onRefreshCaptcha;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: UmpCampusColors.darkBrown,
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: _LanguageSelector(
                    selectedLang: selectedLang,
                    onSelect: onSelectLang,
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'ESPACE NUMÉRIQUE',
                  style: TextStyle(
                    color: UmpCampusColors.accentTeal,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Connexion',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Accédez à votre espace de travail',
                  style: TextStyle(
                    color: Color(0xFFD6C7BE),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 28),
                const _FieldLabel('EMAIL OU IDENTIFIANT'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: _darkInputDecoration(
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
                  decoration: _darkInputDecoration(
                    hint: '••••••••',
                    prefixIcon: Icons.lock_outline,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: const Color(0xFFBBA99E),
                        size: 20,
                      ),
                      onPressed: onToggleObscure,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez saisir votre mot de passe';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                const _FieldLabel('CODE DE SÉCURITÉ'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F3F3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        captchaCode,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                          color: Color(0xFF222222),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: onRefreshCaptcha,
                      tooltip: 'Nouveau code',
                      icon: const Icon(
                        Icons.refresh,
                        color: Color(0xFFD6C7BE),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: captchaController,
                  style: const TextStyle(color: Colors.white),
                  decoration: _darkInputDecoration(
                    hint: 'Recopiez les caractères affichés',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Veuillez recopier le code de sécurité';
                    }
                    if (value.trim().toUpperCase() != captchaCode) {
                      return 'Code de sécurité incorrect';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Veuillez contacter la scolarité pour réinitialiser votre mot de passe.',
                          ),
                        ),
                      );
                    },
                    child: const Text(
                      'Mot de passe oublié ?',
                      style: TextStyle(
                        color: UmpCampusColors.accentTeal,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: onSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: UmpCampusColors.accentOrange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'SE CONNECTER',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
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

  InputDecoration _darkInputDecoration({
    required String hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9E8A7E), fontSize: 14),
      filled: true,
      fillColor: UmpCampusColors.darkBrownSurface,
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: const Color(0xFFBBA99E), size: 20)
          : null,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: UmpCampusColors.darkBrownBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: UmpCampusColors.accentOrange),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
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
        letterSpacing: 0.9,
      ),
    );
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector({
    required this.selectedLang,
    required this.onSelect,
  });

  final String selectedLang;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    const langs = ['FR', 'ع', 'EN'];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: UmpCampusColors.darkBrownSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: UmpCampusColors.darkBrownBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: langs.map((lang) {
          final isSelected = lang == selectedLang;
          return GestureDetector(
            onTap: () => onSelect(lang),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                lang,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? UmpCampusColors.darkBrown
                      : const Color(0xFFD6C7BE),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
