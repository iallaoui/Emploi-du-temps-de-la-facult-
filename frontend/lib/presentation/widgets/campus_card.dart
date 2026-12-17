import 'package:material_ui/material_ui.dart';
import 'ump_logo.dart';

class CampusCard extends StatelessWidget {
  const CampusCard({super.key, required this.child, this.padding = 22});
  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: UmpCampusColors.cardBorder),
    ),
    child: child,
  );
}

class CampusBody extends StatelessWidget {
  const CampusBody({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Center(
      child: SizedBox(
        width: 1050,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: children,
        ),
      ),
    ),
  );
}

class CampusNotice extends StatelessWidget {
  const CampusNotice(
    this.message, {
    super.key,
    this.error = true,
    this.onRetry,
  });
  final String message;
  final bool error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final color = error
        ? Theme.of(context).colorScheme.error
        : UmpCampusColors.textMuted;
    return CampusCard(
      child: Row(
        children: [
          Icon(
            error ? Icons.info_outline : Icons.calendar_month_outlined,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: color)),
          ),
          if (onRetry != null)
            IconButton(
              tooltip: 'Réessayer',
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
    );
  }
}
