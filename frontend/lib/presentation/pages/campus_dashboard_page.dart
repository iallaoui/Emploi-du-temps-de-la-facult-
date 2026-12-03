import 'package:material_ui/material_ui.dart';

import '../widgets/ump_logo.dart';

class CampusDashboardPage extends StatefulWidget {
  const CampusDashboardPage({super.key});

  @override
  State<CampusDashboardPage> createState() => _CampusDashboardPageState();
}

class _CampusDashboardPageState extends State<CampusDashboardPage> {
  String _activeNav = 'Aperçu';

  static const List<_ServiceItem> _services = [
    _ServiceItem(
      title: 'Emploi du temps',
      description: 'Générer et consulter un planning hebdomadaire',
      icon: Icons.calendar_month_outlined,
    ),
    _ServiceItem(
      title: 'Annonces',
      description: 'Changements de salle et avis de scolarité',
      icon: Icons.campaign_outlined,
    ),
    _ServiceItem(
      title: 'Filière & Groupe',
      description: 'Configurer votre semestre et groupe de TD/TP',
      icon: Icons.tune,
    ),
  ];

  void _selectItem(String label, {bool showMessage = true}) {
    setState(() => _activeNav = label);
    if (showMessage) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ouverture : $label'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;
        final sidebar = _CampusSidebar(
          activeNav: _activeNav,
          onSelectNav: (label) {
            if (!isWide) Navigator.of(context).pop();
            if (label == 'Emploi du temps') {
              setState(() => _activeNav = label);
              Navigator.of(context).pushNamed('/generator');
            } else {
              _selectItem(label, showMessage: label != 'Aperçu');
            }
          },
          onLogout: () => Navigator.of(context).pushReplacementNamed('/login'),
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
                      fontSize: 14,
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
                child: LayoutBuilder(
                  builder: (context, contentConstraints) {
                    final minHeight = contentConstraints.maxHeight > 48
                        ? contentConstraints.maxHeight - 48
                        : 0.0;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minHeight),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: _ServicesPanel(
                              services: _services,
                              onTapService: (service) {
                                if (service.title == 'Emploi du temps') {
                                  Navigator.of(context).pushNamed('/generator');
                                } else {
                                  _selectItem(service.title);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    );
                  },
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
    required this.onSelectNav,
    required this.onLogout,
  });

  final String activeNav;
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
                    radius: 3,
                    backgroundColor: UmpCampusColors.accentOrange,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'SUITE CAMPUS',
                    style: TextStyle(
                      color: Color(0xFFE6D8CF),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: UmpCampusColors.darkBrownSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.account_balance_outlined,
                      color: Color(0xFFD6C7BE),
                      size: 17,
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
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  _SidebarNavItem(
                    icon: Icons.grid_view_rounded,
                    label: 'Aperçu',
                    isActive: activeNav == 'Aperçu',
                    onTap: () => onSelectNav('Aperçu'),
                  ),
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(10, 4, 8, 8),
                    child: Text(
                      'SCOLARITÉ',
                      style: TextStyle(
                        color: Color(0xFFBBA99E),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  _SidebarNavItem(
                    icon: Icons.calendar_month_outlined,
                    label: 'Emploi du temps',
                    isActive: activeNav == 'Emploi du temps',
                    onTap: () => onSelectNav('Emploi du temps'),
                  ),
                  _SidebarNavItem(
                    icon: Icons.campaign_outlined,
                    label: 'Annonces',
                    isActive: activeNav == 'Annonces',
                    onTap: () => onSelectNav('Annonces'),
                  ),
                  _SidebarNavItem(
                    icon: Icons.tune,
                    label: 'Filière & Groupe',
                    isActive: activeNav == 'Filière & Groupe',
                    onTap: () => onSelectNav('Filière & Groupe'),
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
                  side: const BorderSide(
                    color: UmpCampusColors.darkBrownBorder,
                  ),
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 40,
          child: Row(
            children: [
              const SizedBox(width: 10),
              Container(
                width: 3,
                height: 18,
                decoration: BoxDecoration(
                  color: isActive
                      ? UmpCampusColors.accentOrange
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                icon,
                size: 17,
                color: isActive ? Colors.white : const Color(0xFFD6C7BE),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isActive ? Colors.white : const Color(0xFFD6C7BE),
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServicesPanel extends StatelessWidget {
  const _ServicesPanel({required this.services, required this.onTapService});

  final List<_ServiceItem> services;
  final ValueChanged<_ServiceItem> onTapService;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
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
                  color: UmpCampusColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: UmpCampusColors.iconBadgeBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${services.length}',
                  style: const TextStyle(
                    color: UmpCampusColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              SizedBox(
                width: 3,
                height: 13,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: UmpCampusColors.accentOrange,
                    borderRadius: BorderRadius.all(Radius.circular(2)),
                  ),
                ),
              ),
              SizedBox(width: 8),
              Text(
                'MON ESPACE ÉTUDIANT',
                style: TextStyle(
                  color: UmpCampusColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 900
                  ? 3
                  : constraints.maxWidth >= 620
                  ? 2
                  : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: services.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 144,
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
  const _ServiceCard({required this.service, required this.onTap});

  final _ServiceItem service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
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
                        color: UmpCampusColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      service.description,
                      style: const TextStyle(
                        color: UmpCampusColors.textMuted,
                        fontSize: 11,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_forward,
                color: UmpCampusColors.accentOrange,
                size: 16,
              ),
            ],
          ),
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
