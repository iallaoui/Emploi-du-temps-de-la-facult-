import 'package:material_ui/material_ui.dart';

import '../widgets/ump_logo.dart';
import 'login_page.dart';

/// Tableau de bord étudiant inspiré de la Suite Campus UMP.
class CampusDashboardPage extends StatefulWidget {
  const CampusDashboardPage({super.key});

  @override
  State<CampusDashboardPage> createState() => _CampusDashboardPageState();
}

class _CampusDashboardPageState extends State<CampusDashboardPage> {
  String _activeNav = 'Aperçu';
  bool _scolariteExpanded = true;
  bool _stagesExpanded = true;

  static const List<_ServiceItem> _services = [
    _ServiceItem(
      title: 'Demandes de documents',
      description: 'Attestations et relevés à demander et télécharger',
      icon: Icons.description_outlined,
    ),
    _ServiceItem(
      title: 'Clubs',
      description: 'Rejoindre un club de votre établissement',
      icon: Icons.emoji_events_outlined,
    ),
    _ServiceItem(
      title: 'Événements',
      description: 'Conférences, ateliers, compétitions : inscrivez-vous...',
      icon: Icons.confirmation_number_outlined,
    ),
    _ServiceItem(
      title: 'Vie associative',
      description: 'Espace bureau, assemblées et élections de mes clubs',
      icon: Icons.groups_outlined,
    ),
    _ServiceItem(
      title: 'Billets & calendrier',
      description:
          'Mes billets d\'événements, le calendrier, les enquêtes et les...',
      icon: Icons.calendar_today_outlined,
    ),
    _ServiceItem(
      title: 'Sport universitaire',
      description: 'Équipes, licence, entraînements, matchs et...',
      icon: Icons.sports_soccer_outlined,
    ),
    _ServiceItem(
      title: 'Engagement',
      description: 'Suivi de votre engagement étudiant et activités',
      icon: Icons.volunteer_activism_outlined,
    ),
    _ServiceItem(
      title: 'Mobilité internationale',
      description: 'Appels à candidatures, mes dossiers de mobilité...',
      icon: Icons.flight_takeoff_outlined,
    ),
    _ServiceItem(
      title: 'Profil',
      description: 'Informations personnelles et parcours académique',
      icon: Icons.person_outline,
    ),
    _ServiceItem(
      title: 'Emploi du temps',
      description: 'Consulter votre emploi du temps hebdomadaire',
      icon: Icons.schedule_outlined,
    ),
  ];

  void _onSelectItem(String label) {
    setState(() => _activeNav = label);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Ouverture : $label'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;
        final sidebar = _CampusSidebar(
          activeNav: _activeNav,
          scolariteExpanded: _scolariteExpanded,
          stagesExpanded: _stagesExpanded,
          onToggleScolarite: () =>
              setState(() => _scolariteExpanded = !_scolariteExpanded),
          onToggleStages: () =>
              setState(() => _stagesExpanded = !_stagesExpanded),
          onSelectNav: (label) {
            if (!isWide) Navigator.of(context).pop();
            _onSelectItem(label);
          },
          onLogout: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const LoginPage()),
            );
          },
        );

        return Scaffold(
          backgroundColor: UmpCampusColors.pageBackground,
          appBar: isWide
              ? null
              : AppBar(
                  backgroundColor: UmpCampusColors.darkBrown,
                  foregroundColor: Colors.white,
                  title: const Text(
                    'SUITE CAMPUS',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
          drawer: isWide ? null : Drawer(child: sidebar),
          body: Row(
            children: [
              if (isWide) SizedBox(width: 260, child: sidebar),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _RequestsSummaryCard(count: 0),
                      const SizedBox(height: 20),
                      _ServicesSection(
                        services: _services,
                        onTapService: (service) => _onSelectItem(service.title),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CampusSidebar extends StatelessWidget {
  const _CampusSidebar({
    required this.activeNav,
    required this.scolariteExpanded,
    required this.stagesExpanded,
    required this.onToggleScolarite,
    required this.onToggleStages,
    required this.onSelectNav,
    required this.onLogout,
  });

  final String activeNav;
  final bool scolariteExpanded;
  final bool stagesExpanded;
  final VoidCallback onToggleScolarite;
  final VoidCallback onToggleStages;
  final ValueChanged<String> onSelectNav;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: UmpCampusColors.darkBrown,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 4,
                    backgroundColor: UmpCampusColors.accentOrange,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'SUITE CAMPUS',
                    style: TextStyle(
                      color: Color(0xFFE6D8CF),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const UmpDiamondLogo(
                  size: 54,
                  showUniversityName: false,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: UmpCampusColors.darkBrownSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: UmpCampusColors.darkBrownBorder),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.apartment_outlined,
                      color: Color(0xFFD6C7BE),
                      size: 16,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Faculté des Sciences Oujda',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _SidebarNavItem(
                    icon: Icons.grid_view_rounded,
                    label: 'Aperçu',
                    isActive: activeNav == 'Aperçu',
                    onTap: () => onSelectNav('Aperçu'),
                  ),
                  const SizedBox(height: 14),
                  _SidebarSectionHeader(
                    title: 'SCOLARITÉ',
                    expanded: scolariteExpanded,
                    onTap: onToggleScolarite,
                  ),
                  if (scolariteExpanded) ...[
                    _SidebarNavItem(
                      icon: Icons.description_outlined,
                      label: 'Demandes de documents',
                      isActive: activeNav == 'Demandes de documents',
                      onTap: () => onSelectNav('Demandes de documents'),
                    ),
                    _SidebarNavItem(
                      icon: Icons.school_outlined,
                      label: 'Bourse',
                      isActive: activeNav == 'Bourse',
                      onTap: () => onSelectNav('Bourse'),
                    ),
                    _SidebarNavItem(
                      icon: Icons.schedule_outlined,
                      label: 'Emploi du temps',
                      isActive: activeNav == 'Emploi du temps',
                      onTap: () => onSelectNav('Emploi du temps'),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _SidebarSectionHeader(
                    title: 'STAGES',
                    expanded: stagesExpanded,
                    onTap: onToggleStages,
                  ),
                  if (stagesExpanded)
                    _SidebarNavItem(
                      icon: Icons.work_outline,
                      label: 'Stages PVE',
                      isActive: activeNav == 'Stages PVE',
                      onTap: () => onSelectNav('Stages PVE'),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: OutlinedButton.icon(
                onPressed: onLogout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE6D8CF),
                  side: const BorderSide(color: UmpCampusColors.darkBrownBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.logout, size: 16),
                label: const Text('Déconnexion'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarSectionHeader extends StatelessWidget {
  const _SidebarSectionHeader({
    required this.title,
    required this.expanded,
    required this.onTap,
  });

  final String title;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFBBA99E),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            Icon(
              expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: const Color(0xFFBBA99E),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: isActive ? UmpCampusColors.darkBrownSurface : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        onTap: onTap,
        leading: Icon(
          icon,
          size: 18,
          color: isActive ? Colors.white : const Color(0xFFD6C7BE),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : const Color(0xFFD6C7BE),
            fontSize: 13,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _RequestsSummaryCard extends StatelessWidget {
  const _RequestsSummaryCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: UmpCampusColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: UmpCampusColors.iconBadgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    color: UmpCampusColors.accentOrange,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'DEMANDES',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: UmpCampusColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: UmpCampusColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServicesSection extends StatelessWidget {
  const _ServicesSection({
    required this.services,
    required this.onTapService,
  });

  final List<_ServiceItem> services;
  final ValueChanged<_ServiceItem> onTapService;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: UmpCampusColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mes services',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: UmpCampusColors.textPrimary,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: UmpCampusColors.iconBadgeBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${services.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: UmpCampusColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 3,
                height: 14,
                decoration: BoxDecoration(
                  color: UmpCampusColors.accentOrange,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'MON ESPACE ÉTUDIANT',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: UmpCampusColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final crossAxisCount = width >= 900
                  ? 3
                  : width >= 560
                      ? 2
                      : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: services.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 98,
                ),
                itemBuilder: (context, index) {
                  final service = services[index];
                  return _ServiceCard(
                    service: service,
                    onTap: () => onTapService(service),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.onTap,
  });

  final _ServiceItem service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: UmpCampusColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: UmpCampusColors.iconBadgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                service.icon,
                color: UmpCampusColors.accentOrange,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: UmpCampusColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    service.description,
                    style: const TextStyle(
                      fontSize: 11,
                      color: UmpCampusColors.textMuted,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward,
              size: 16,
              color: UmpCampusColors.accentOrange,
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceItem {
  const _ServiceItem({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;
}
