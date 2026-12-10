import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../../widgets/brand/brand_lockup.dart';

/// Shell for the parent area with a left sidebar. Wraps each parent route
/// (Dashboard, Catalog, Sync, Downloads, Updates, Contacts, Screen Time,
/// Settings, About) in a consistent frame.
class ParentShellScreen extends StatelessWidget {
  const ParentShellScreen({super.key, required this.child});

  final Widget child;

  static const _items = <_NavItem>[
    _NavItem(route: '/parent', label: 'Dashboard', icon: Icons.dashboard_outlined),
    _NavItem(route: '/parent/catalog', label: 'Katalog', icon: Icons.collections_bookmark_outlined),
    _NavItem(route: '/parent/sync', label: 'Sinkron', icon: Icons.sync),
    _NavItem(route: '/parent/downloads', label: 'Unduhan', icon: Icons.download_for_offline_outlined),
    _NavItem(route: '/parent/updates', label: 'Pembaruan', icon: Icons.system_update),
    _NavItem(route: '/parent/contacts', label: 'Kontak', icon: Icons.contact_phone_outlined),
    _NavItem(route: '/parent/screen-time', label: 'Waktu Layar', icon: Icons.schedule_outlined),
    _NavItem(route: '/parent/settings', label: 'Pengaturan', icon: Icons.settings_outlined),
    _NavItem(route: '/parent/about', label: 'Tentang', icon: Icons.privacy_tip_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 720;
    return Scaffold(
      backgroundColor: EunaColors.warmCream,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(context),
            Expanded(
              child: isWide
                  ? Row(
                      children: [
                        _sidebar(context, isWide),
                        Expanded(child: child),
                      ],
                    )
                  : child,
            ),
            _kioskHint(),
          ],
        ),
      ),
      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: EunaColors.warmCreamDeep,
              child: _SidebarContent(items: _items),
            ),
    );
  }

  Widget _topBar(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 720;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: EunaColors.warmCreamDeep,
      child: Row(
        children: [
          if (!isWide)
            IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          BrandLockup(scale: 0.45, showTagline: false),
          const Spacer(),
          TextButton.icon(
            onPressed: () => context.go('/child'),
            icon: const Icon(Icons.exit_to_app),
            label: const Text('Keluar Parent Mode'),
          ),
        ],
      ),
    );
  }

  Widget _sidebar(BuildContext context, bool isWide) {
    return Container(
      width: 220,
      color: EunaColors.warmCreamDeep,
      child: _SidebarContent(items: _items),
    );
  }

  Widget _kioskHint() {
    return const Padding(
      padding: EdgeInsets.all(8),
      child: Text(
        'Kiosk Mode memerlukan provisioning Android Device Owner.',
        style: TextStyle(fontSize: 11),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  const _SidebarContent({required this.items});
  final List<_NavItem> items;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: items.map((item) {
        final selected = location == item.route;
        return ListTile(
          selected: selected,
          selectedTileColor: EunaColors.skyBlue.withValues(alpha: 0.25),
          leading: Icon(item.icon, color: EunaColors.softNavy),
          title: Text(
            item.label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: EunaColors.softNavy,
            ),
          ),
          onTap: () {
            context.go(item.route);
            if (Scaffold.of(context).hasDrawer) {
              Navigator.of(context).pop();
            }
          },
          minVerticalPadding: 12,
        );
      }).toList(),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.route,
    required this.label,
    required this.icon,
  });
  final String route;
  final String label;
  final IconData icon;
}
