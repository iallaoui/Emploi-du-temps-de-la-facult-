import 'package:flutter/material.dart';

import '../widgets/ump_logo.dart';

class ProfessorDashboardPage extends StatelessWidget {
  const ProfessorDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UmpCampusColors.pageBackground,
      appBar: AppBar(
        backgroundColor: UmpCampusColors.darkBrown,
        foregroundColor: Colors.white,
        title: const Text('Espace professeur'),
        actions: [
          TextButton.icon(
            onPressed: () =>
                Navigator.of(context).pushReplacementNamed('/login'),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Déconnexion'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: UmpCampusColors.cardBorder),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bienvenue dans votre espace enseignant',
                        style: TextStyle(
                          color: UmpCampusColors.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Retrouvez les outils disponibles pour organiser '
                        'et consulter les activités pédagogiques.',
                        style: TextStyle(
                          color: UmpCampusColors.textMuted,
                          height: 1.5,
                        ),
                      ),
                      SizedBox(height: 16),
                      _DemoNotice(),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final twoColumns = constraints.maxWidth >= 600;
                    final cardWidth = twoColumns
                        ? (constraints.maxWidth - 14) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: _ProfessorServiceCard(
                            title: 'Mon agenda',
                            description:
                                'Consulter les cours, TD et TP qui vous sont '
                                'attribués.',
                            icon: Icons.calendar_month_outlined,
                            onTap: () => Navigator.of(
                              context,
                            ).pushNamed('/professor-agenda'),
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: _ProfessorServiceCard(
                            title: 'Générateur de planning',
                            description:
                                'Préparer un emploi du temps sans conflits '
                                'de salles ou d’horaires.',
                            icon: Icons.auto_awesome,
                            onTap: () =>
                                Navigator.of(context).pushNamed('/generator'),
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: _ProfessorServiceCard(
                            title: 'Annonces',
                            description:
                                'Consulter les informations et changements '
                                'partagés sur la plateforme.',
                            icon: Icons.campaign_outlined,
                            onTap: () => Navigator.of(
                              context,
                            ).pushNamed('/announcements'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: UmpCampusColors.iconBadgeBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.info_outline,
            size: 16,
            color: UmpCampusColors.accentOrange,
          ),
          SizedBox(width: 7),
          Text(
            'Mode démonstration — authentification non activée',
            style: TextStyle(
              color: UmpCampusColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfessorServiceCard extends StatelessWidget {
  const _ProfessorServiceCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: UmpCampusColors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: UmpCampusColors.iconBadgeBg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: UmpCampusColors.accentOrange),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: UmpCampusColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: const TextStyle(
                        color: UmpCampusColors.textMuted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward,
                size: 17,
                color: UmpCampusColors.accentOrange,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
