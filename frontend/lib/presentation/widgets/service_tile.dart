import 'package:material_ui/material_ui.dart';
import '../../data/auth/demo_auth_repository.dart';
import 'ump_logo.dart';

class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () async {
      await DemoAuthRepository.instance.signOut();
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
      }
    },
    style: TextButton.styleFrom(foregroundColor: Colors.white),
    icon: const Icon(Icons.logout, size: 18),
    label: compact ? const SizedBox.shrink() : const Text('Déconnexion'),
  );
}

class ServiceTile extends StatelessWidget {
  const ServiceTile({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.route,
  });
  final String title, description, route;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card.outlined(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.all(16),
      leading: Icon(icon, color: UmpCampusColors.accentOrange),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(description),
      trailing: const Icon(Icons.arrow_forward, size: 18),
      onTap: () => Navigator.pushNamed(context, route),
    ),
  );
}
