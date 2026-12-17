import '../../data/supabase_client.dart';
import '../../data/supabase_timetable_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/auth/demo_auth_repository.dart';
import '../widgets/ump_logo.dart';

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
  String? _error;
  bool _submitting = false;

  static final auth = DemoAuthRepository.instance;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    DemoAuthProfile? profile;
    bool ready = false;
    try {
      profile = await auth.signIn(
        identifier: _emailController.text,
        password: _passwordController.text,
      );
      if (profile != null && !profile.isGenerator) {
        final planning = SupabaseTimetableRepository();
        try {
          await planning.sessions();
          ready = auth.profileSaved && planning.calendarSaved;
        } catch (_) {
          // L’accès en ligne reste possible même si la synchronisation échoue.
        }
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = isConnectionError(error)
              ? 'Connexion Internet requise pour ouvrir une nouvelle session.'
              : serviceError(error),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
    if (!mounted) return;
    if (profile == null) {
      setState(() => _error = 'Identifiants incorrects ou profil introuvable.');
      return;
    }

    if (!profile.isGenerator) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ready
                ? 'Planning enregistré sur cet appareil pour la consultation hors ligne.'
                : 'Planning non synchronisé. Ouvrez votre planning avec Internet avant de passer hors ligne.',
          ),
        ),
      );
    }
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(profile.homeRoute, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final brand = _BrandPanel(compact: !wide);
    final form = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: SizedBox(width: 380, child: _form()),
    );
    final login = Container(
      color: UmpCampusColors.darkBrown,
      alignment: Alignment.center,
      child: wide ? SingleChildScrollView(child: form) : form,
    );
    return Scaffold(
      body: wide
          ? Row(
              children: [
                Expanded(flex: 11, child: SingleChildScrollView(child: brand)),
                Expanded(flex: 9, child: login),
              ],
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [brand, login],
              ),
            ),
    );
  }

  Widget _form() => Form(
    key: _formKey,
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
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ],
        const SizedBox(height: 24),
        _fieldLabel('EMAIL OU IDENTIFIANT'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _emailController,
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
        _fieldLabel('MOT DE PASSE'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          style: const TextStyle(color: Colors.white),
          decoration: _inputDecoration(
            hint: '••••••••',
            prefixIcon: Icons.lock_outline,
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              tooltip: _obscurePassword
                  ? 'Afficher le mot de passe'
                  : 'Masquer le mot de passe',
              icon: Icon(
                _obscurePassword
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
          child: ElevatedButton.icon(
            onPressed: _submitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: UmpCampusColors.accentOrange,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              elevation: 0,
            ),
            icon: const Icon(Icons.arrow_forward, size: 18),
            label: const Text('SE CONNECTER'),
          ),
        ),
      ],
    ),
  );

  InputDecoration _inputDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9E8A7E), fontSize: 14),
      filled: true,
      fillColor: UmpCampusColors.darkBrownSurface,
      prefixIcon: Icon(prefixIcon, color: const Color(0xFFBBA99E), size: 20),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border(UmpCampusColors.darkBrownBorder),
      focusedBorder: border(UmpCampusColors.accentOrange),
      errorBorder: border(Colors.redAccent),
      focusedErrorBorder: border(Colors.redAccent),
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
          Image.asset(
            'assets/logo/logo_horizontal.png',
            width: compact ? 300 : 420,
            fit: BoxFit.contain,
            semanticLabel: 'Emploi du temps, Faculté des Sciences d’Oujda',
          ),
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

Widget _fieldLabel(String text) => Text(
  text,
  style: const TextStyle(
    color: Color(0xFFD6C7BE),
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  ),
);
