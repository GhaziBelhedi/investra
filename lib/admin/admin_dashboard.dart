import 'package:flutter/material.dart';
import '../design/admin/admin_design.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'manage_categories.dart';


class AdminDashboard extends StatefulWidget {
  final String businessId;
  const AdminDashboard({super.key, required this.businessId});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  int _tab = 0;

  final List<_NavItem> _navItems = const [
    _NavItem(Icons.dashboard_rounded, 'Aperçu'),
    _NavItem(Icons.people_rounded, 'Utilisateurs'),
    _NavItem(Icons.local_offer_rounded, 'Promos'),
    _NavItem(Icons.settings_rounded, 'Paramètres'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminDesign.bg,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              Expanded(child: _buildBody()),
            ],
          ),
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: _buildNav(),
          ),
        ],
      ),
    );
  }

  // ── HEADER ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        color: AdminDesign.surface,
        border: const Border(bottom: BorderSide(color: AdminDesign.border, width: 0.5)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              // Investra Icon
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AdminDesign.primary, AdminDesign.primarySoft],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AdminDesign.primary.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.shield_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Investra Admin',
                    style: TextStyle(
                      color: AdminDesign.textDark,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    _navItems[_tab].label,
                    style: const TextStyle(
                      color: AdminDesign.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Logout Pill
              GestureDetector(
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AdminDesign.red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminDesign.red.withOpacity(0.1)),
                  ),
                  child: const Icon(Icons.logout_rounded, color: AdminDesign.red, size: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── BODY ──────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    switch (_tab) {
      case 0:
        return const _OverviewTab();
      case 1:
        return const _UsersTab();
      case 2:
        return const _PromosTab();
      case 3:
        return const _SettingsTab();
      default:
        return const _OverviewTab();
    }
  }

  // ── BOTTOM NAV ────────────────────────────────────────────────────────────
  Widget _buildNav() {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: AdminDesign.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AdminDesign.textDark.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_navItems.length, (i) {
            final active = _tab == i;
            return GestureDetector(
              onTap: () => setState(() => _tab = i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: active ? AdminDesign.primary.withOpacity(0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _navItems[i].icon,
                      color: active ? AdminDesign.primary : AdminDesign.textMuted.withOpacity(0.6),
                      size: 24,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _navItems[i].label,
                      style: TextStyle(
                        color: active ? AdminDesign.primary : AdminDesign.textMuted.withOpacity(0.6),
                        fontSize: 10,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  TAB 0 — OVERVIEW
// ═══════════════════════════════════════════════════════════════════════════
class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (ctx, usersSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream:
              FirebaseFirestore.instance.collection('promos').snapshots(),
          builder: (ctx, promosSnap) {
            final totalUsers = usersSnap.data?.docs.length ?? 0;
            final clients = usersSnap.data?.docs
                    .where((d) => (d.data() as Map)['role'] == 'client')
                    .length ??
                0;
            final businesses = usersSnap.data?.docs
                    .where((d) => (d.data() as Map)['role'] == 'entreprise')
                    .length ??
                0;
            final totalPromos = promosSnap.data?.docs.length ?? 0;
            final pending = promosSnap.data?.docs
                    .where((d) => (d.data() as Map)['status'] == 'pending')
                    .length ??
                0;
            final approved = promosSnap.data?.docs
                    .where((d) => (d.data() as Map)['status'] == 'approved')
                    .length ??
                0;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('Vue d\'ensemble', Icons.bar_chart_rounded),
                  const SizedBox(height: 16),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.35,
                    children: [
                      _StatCard(
                        icon: Icons.people_rounded,
                        label: 'Utilisateurs',
                        value: totalUsers.toString(),
                        color: AdminDesign.primarySoft,
                      ),
                      _StatCard(
                        icon: Icons.person_outline_rounded,
                        label: 'Clients',
                        value: clients.toString(),
                        color: AdminDesign.green,
                      ),
                      _StatCard(
                        icon: Icons.store_outlined,
                        label: 'Entreprises',
                        value: businesses.toString(),
                        color: AdminDesign.amber,
                      ),
                      _StatCard(
                        icon: Icons.local_offer_outlined,
                        label: 'Promos',
                        value: totalPromos.toString(),
                        color: AdminDesign.primary,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  _sectionTitle('Promos en attente', Icons.hourglass_top_rounded),
                  const SizedBox(height: 12),

                  // Pending badge
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AdminDesign.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AdminDesign.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AdminDesign.amber.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.pending_actions_rounded,
                              color: AdminDesign.amber, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$pending promo(s) en attente',
                              style: const TextStyle(
                                  color: AdminDesign.textDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$approved approuvée(s) · $totalPromos total',
                              style: const TextStyle(
                                  color: AdminDesign.textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _sectionTitle('Activité récente', Icons.timeline_rounded),
                  const SizedBox(height: 12),

                  _RecentActivity(),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  TAB 1 — USERS
// ═══════════════════════════════════════════════════════════════════════════
class _UsersTab extends StatefulWidget {
  const _UsersTab();

  @override
  State<_UsersTab> createState() => _UsersTabState();
}
class _UsersTabState extends State<_UsersTab> {
  String _filter = 'tous';
  String _search = '';
  String _statusFilter = 'all';

  final List<(String, String)> _roleFilters = [
    ('tous', 'Tous'),
    ('client', 'Clients'),
    ('entreprise', 'Entreprises'),
    ('admin', 'Admins'),
  ];

  final List<(String, String, Color)> _statusFilters = [
    ('all', 'Tous', AdminDesign.primary),
    ('active', 'Actifs', AdminDesign.green),
    ('pending', 'En attente', AdminDesign.amber),
    ('rejected', 'Refusés', AdminDesign.red),
    ('suspended', 'Suspendus', AdminDesign.textMuted),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: _SearchBar(
            hint: 'Rechercher un utilisateur...',
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        // Filters
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: _roleFilters.map((f) {
              final active = _filter == f.$1;
              return GestureDetector(
                onTap: () => setState(() => _filter = f.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color:
                        active ? AdminDesign.primary : AdminDesign.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: active ? AdminDesign.shadow : null,
                    border: Border.all(
                        color: active ? AdminDesign.primary : AdminDesign.border, width: 0.5),
                  ),
                  child: Text(
                    f.$2,
                    style: TextStyle(
                      color: active ? AdminDesign.white : AdminDesign.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        // Status Filters
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: _statusFilters.map((f) {
              final active = _statusFilter == f.$1;
              return GestureDetector(
                onTap: () => setState(() => _statusFilter = f.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: active ? f.$3.withOpacity(0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: active ? f.$3 : Colors.transparent, width: 1),
                  ),
                  child: Center(
                    child: Text(
                      f.$2,
                      style: TextStyle(
                        color: active ? f.$3 : AdminDesign.textMuted,
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        // List
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .snapshots(),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(
                    child: CircularProgressIndicator(color: AdminDesign.primary));
              }

              var docs = snap.data!.docs.where((d) {
                final data = d.data() as Map<String, dynamic>;
                final role = data['role'] ?? 'client';
                final status = data['status'] ?? 'active';
                final name =
                    (data['name'] ?? '').toString().toLowerCase();
                final email =
                    (data['email'] ?? '').toString().toLowerCase();
                final q = _search.toLowerCase();

                final roleMatch =
                    _filter == 'tous' || role == _filter;
                final statusMatch =
                    _statusFilter == 'all' || status == _statusFilter;
                final searchMatch = q.isEmpty ||
                    name.contains(q) ||
                    email.contains(q);

                return roleMatch && statusMatch && searchMatch;
              }).toList();

              if (docs.isEmpty) {
                return _emptyState('Aucun utilisateur trouvé');
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                itemCount: docs.length,
                itemBuilder: (_, i) => _UserTile(doc: docs[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  TAB 2 — PROMOS
// ═══════════════════════════════════════════════════════════════════════════
class _PromosTab extends StatefulWidget {
  const _PromosTab();

  @override
  State<_PromosTab> createState() => _PromosTabState();
}

class _PromosTabState extends State<_PromosTab> {
  String _filter = 'tous';

  final List<(String, String, Color)> _filters = [
    ('tous', 'Tous', AdminDesign.primarySoft),
    ('pending', 'En attente', AdminDesign.amber),
    ('approved', 'Approuvés', AdminDesign.green),
    ('rejected', 'Rejetés', AdminDesign.red),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filter chips
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _filters.map((f) {
                final active = _filter == f.$1;
                return GestureDetector(
                  onTap: () => setState(() => _filter = f.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: active
                          ? f.$3.withOpacity(0.18)
                          : AdminDesign.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color:
                              active ? f.$3 : AdminDesign.border),
                    ),
                    child: Text(
                      f.$2,
                      style: TextStyle(
                        color: active ? f.$3 : AdminDesign.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        // List
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('promos')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(
                    child: CircularProgressIndicator(color: AdminDesign.primary));
              }

              var docs = snap.data!.docs.where((d) {
                final data = d.data() as Map<String, dynamic>;
                final status = data['status'] ?? 'pending';
                return _filter == 'tous' || status == _filter;
              }).toList();

              if (docs.isEmpty) {
                return _emptyState('Aucune promo trouvée');
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                itemCount: docs.length,
                itemBuilder: (_, i) => _PromoTile(doc: docs[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  TAB 3 — SETTINGS
// ═══════════════════════════════════════════════════════════════════════════
class _SettingsTab extends StatelessWidget {
  const _SettingsTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _sectionTitle('Paramètres', Icons.settings_rounded),
        const SizedBox(height: 20),

        _SettingsTile(
          icon: Icons.admin_panel_settings_rounded,
          color: AdminDesign.primary,
          title: 'Gestion des admins',
          subtitle: 'Ajouter ou retirer des administrateurs',
          onTap: () => _showAdminManagement(context),
        ),

        _SettingsTile(
          icon: Icons.store_rounded,
          color: AdminDesign.amber,
          title: 'Validation entreprises',
          subtitle: 'Approuver les nouvelles entreprises',
          onTap: () => _showPendingBusinesses(context),
        ),

        _SettingsTile(
          icon: Icons.category_rounded,
          color: AdminDesign.green,
          title: 'Catégories',
          subtitle: 'Gérer les catégories de commerce',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ManageCategoriesScreen()),
            );
          },
        ),

        _SettingsTile(
          icon: Icons.bar_chart_rounded,
          color: AdminDesign.primarySoft,
          title: 'Statistiques globales',
          subtitle: 'Exporter les données de la plateforme',
          onTap: () {},
        ),

        const SizedBox(height: 20),
        _sectionTitle('Danger Zone', Icons.warning_amber_rounded),
        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(
            color: AdminDesign.red.withOpacity(0.05),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AdminDesign.red.withOpacity(0.25)),
          ),
          child: Column(
            children: [
              _SettingsTile(
                icon: Icons.delete_sweep_rounded,
                color: AdminDesign.red,
                title: 'Supprimer promos expirées',
                subtitle: 'Nettoyage automatique de la base de données',
                onTap: () => _confirmDelete(context),
                noBorder: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAdminManagement(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AdminDesign.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gestion des admins',
              style: TextStyle(
                  color: AdminDesign.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'admin')
                  .snapshots(),
              builder: (ctx, snap) {
                if (!snap.hasData) {
                  return const Center(
                      child: CircularProgressIndicator(color: AdminDesign.primary));
                }
                final admins = snap.data!.docs;
                if (admins.isEmpty) {
                  return const Text('Aucun admin trouvé.',
                      style: TextStyle(color: Colors.white38));
                }
                return Column(
                  children: admins.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: AdminDesign.primary.withOpacity(0.2),
                        child: const Icon(Icons.person, color: AdminDesign.primary),
                      ),
                      title: Text(data['name'] ?? 'Admin',
                          style: const TextStyle(color: AdminDesign.white)),
                      subtitle: Text(data['email'] ?? '',
                          style:
                              const TextStyle(color: Colors.white38, fontSize: 12)),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPendingBusinesses(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminDesign.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AdminDesign.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Entreprises en attente',
                style: TextStyle(
                    color: AdminDesign.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('role', isEqualTo: 'entreprise')
                    .where('status', isEqualTo: 'pending')
                    .snapshots(),
                builder: (ctx, snap) {
                  if (!snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator(color: AdminDesign.primary));
                  }
                  final docs = snap.data!.docs;
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text('Aucune entreprise en attente.',
                          style: TextStyle(color: Colors.white38)),
                    );
                  }
                  return ListView.builder(
                    controller: ctrl,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: docs.length,
                    itemBuilder: (_, i) => _UserTile(doc: docs[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AdminDesign.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirmer la suppression',
            style: TextStyle(color: AdminDesign.white)),
        content: const Text(
          'Supprimer toutes les promos avec le statut "rejected" ?',
          style: TextStyle(color: Colors.white54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler',
                style: TextStyle(color: Colors.white38)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final snap = await FirebaseFirestore.instance
                  .collection('promos')
                  .where('status', isEqualTo: 'rejected')
                  .get();
              for (final doc in snap.docs) {
                await doc.reference.delete();
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Promos rejetées supprimées.'),
                    backgroundColor: AdminDesign.green,
                  ),
                );
              }
            },
            child: const Text('Supprimer',
                style: TextStyle(color: AdminDesign.red)),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  WIDGETS PARTAGÉS
// ═══════════════════════════════════════════════════════════════════════════

  Widget _StatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AdminDesign.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AdminDesign.shadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -15,
              top: -15,
              child: Icon(icon, size: 80, color: color.withOpacity(0.04)),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          color: AdminDesign.textDark,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                      Text(
                        label,
                        style: const TextStyle(
                          color: AdminDesign.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

class _UserTile extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _UserTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final role = data['role'] ?? 'client';
    final status = data['status'] ?? 'active';

    Color roleColor;
    switch (role) {
      case 'admin':
        roleColor = AdminDesign.primary;
        break;
      case 'entreprise':
        roleColor = AdminDesign.amber;
        break;
      default:
        roleColor = AdminDesign.green;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminDesign.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AdminDesign.shadow,
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 22,
            backgroundColor: roleColor.withOpacity(0.15),
            child: Text(
              (data['name'] ?? '?').toString().isNotEmpty
                  ? (data['name'] as String)[0].toUpperCase()
                  : '?',
              style: TextStyle(
                  color: roleColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['name'] ?? 'Inconnu',
                  style: const TextStyle(
                      color: AdminDesign.textDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  data['email'] ?? '',
                  style: const TextStyle(
                      color: AdminDesign.textMuted, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Role badge
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Badge(label: role.toUpperCase(), color: roleColor),
              if (status != 'active') ...[
                const SizedBox(height: 6),
                _Badge(
                  label: status == 'pending' ? 'EN ATTENTE' : status.toUpperCase(),
                  color: status == 'pending' 
                      ? AdminDesign.amber 
                      : status == 'rejected' || status == 'suspended' 
                          ? AdminDesign.red 
                          : AdminDesign.textMuted,
                ),
              ],
            ],
          ),
          // More menu
          PopupMenuButton<String>(
            color: AdminDesign.surface,
            icon: const Icon(Icons.more_vert, color: AdminDesign.textMuted, size: 20),
            onSelected: (val) => _handleUserAction(context, val, doc),
            itemBuilder: (_) => [
              _menuItem('Voir profil', Icons.person_outline),
              if (role != 'admin')
                _menuItem('Promouvoir admin', Icons.admin_panel_settings_rounded),
              if (role == 'entreprise' && status == 'pending')
                _menuItem('Approuver entreprise', Icons.check_circle_outline, color: AdminDesign.green),
              if (role == 'entreprise' && status == 'pending')
                _menuItem('Refuser entreprise', Icons.cancel_outlined, color: AdminDesign.red),
              if (status == 'active')
                _menuItem('Suspendre', Icons.block_flipped, color: AdminDesign.red),
              if (status == 'suspended' || status == 'rejected')
                _menuItem('Réactiver', Icons.refresh_rounded, color: AdminDesign.green),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String label, IconData icon,
      {Color color = AdminDesign.textDark}) {
    return PopupMenuItem<String>(
      value: label,
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _handleUserAction(
      BuildContext context, String action, QueryDocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    switch (action) {
      case 'Promouvoir admin':
        await doc.reference.update({'role': 'admin'});
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('${data['name']} promu administrateur.'),
              backgroundColor: AdminDesign.primary,
            ),
          );
        }
        break;
      case 'Approuver entreprise':
      case 'Réactiver':
        await doc.reference.update({'status': 'active'});
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${data['name']} est maintenant actif.'),
              backgroundColor: AdminDesign.green,
            ),
          );
        }
        break;
      case 'Refuser entreprise':
        await doc.reference.update({'status': 'rejected'});
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${data['name']} a été refusé.'),
              backgroundColor: AdminDesign.red,
            ),
          );
        }
        break;
      case 'Suspendre':
        await doc.reference.update({'status': 'suspended'});
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${data['name']} suspendu(e).'),
              backgroundColor: AdminDesign.amber,
            ),
          );
        }
        break;
    }
  }
}

class _PromoTile extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _PromoTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final status = data['status'] ?? 'pending';

    Color statusColor;
    IconData statusIcon;
    switch (status) {
      case 'approved':
        statusColor = AdminDesign.green;
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'rejected':
        statusColor = AdminDesign.red;
        statusIcon = Icons.cancel_rounded;
        break;
      default:
        statusColor = AdminDesign.amber;
        statusIcon = Icons.pending_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminDesign.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AdminDesign.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Category icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AdminDesign.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.local_offer_rounded,
                    color: AdminDesign.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['title'] ?? 'Sans titre',
                      style: const TextStyle(
                          color: AdminDesign.textDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data['description'] ?? '',
                      style: const TextStyle(
                          color: AdminDesign.textMuted, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Status badge
              Row(
                children: [
                  Icon(statusIcon, color: statusColor, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    status,
                    style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
          // Meta info
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                _MetaChip(
                    label: '-${data['discount'] ?? 0}%',
                    color: AdminDesign.amber),
                const SizedBox(width: 8),
                _MetaChip(
                  label: data['category'] ?? 'général',
                  color: AdminDesign.primarySoft,
                ),
                const Spacer(),
                // Actions (only for pending)
                if (status == 'pending') ...[
                  _ActionBtn(
                    icon: Icons.check_rounded,
                    color: AdminDesign.green,
                    onTap: () => _updateStatus(context, 'approved'),
                  ),
                  const SizedBox(width: 8),
                  _ActionBtn(
                    icon: Icons.close_rounded,
                    color: AdminDesign.red,
                    onTap: () => _updateStatus(context, 'rejected'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _updateStatus(BuildContext context, String newStatus) async {
    await doc.reference.update({'status': newStatus});
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newStatus == 'approved'
              ? '✅ Promo approuvée !'
              : '❌ Promo rejetée.'),
          backgroundColor: newStatus == 'approved' ? AdminDesign.green : AdminDesign.red,
        ),
      );
    }
  }
}

class _RecentActivity extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('promos')
          .orderBy('createdAt', descending: true)
          .limit(5)
          .snapshots(),
      builder: (ctx, snap) {
        if (!snap.hasData || snap.data!.docs.isEmpty) {
          return _emptyState('Aucune activité récente');
        }
        return Column(
          children: snap.data!.docs.map((doc) {
            final d = doc.data() as Map<String, dynamic>;
            final status = d['status'] ?? 'pending';
            Color c = status == 'approved'
                ? AdminDesign.green
                : status == 'rejected'
                    ? AdminDesign.red
                    : AdminDesign.amber;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AdminDesign.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AdminDesign.shadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d['title'] ?? 'Promo',
                          style: const TextStyle(
                              color: AdminDesign.textDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 14),
                        ),
                        Text(
                          status,
                          style: TextStyle(color: c, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '-${d['discount'] ?? 0}%',
                    style: const TextStyle(
                        color: AdminDesign.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 15),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// ─── SMALL WIDGETS ────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style:
            TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final Color color;
  const _MetaChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style:
              TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminDesign.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminDesign.border),
      ),
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(color: AdminDesign.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
          prefixIcon:
              const Icon(Icons.search_rounded, color: Colors.white38, size: 20),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool noBorder;

  const _SettingsTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.noBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: noBorder ? 0 : 12),
        padding: const EdgeInsets.all(16),
        decoration: noBorder
            ? null
            : BoxDecoration(
                color: AdminDesign.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AdminDesign.shadow,
              ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: AdminDesign.textDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AdminDesign.textMuted, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Colors.white24, size: 20),
          ],
        ),
      ),
    );
  }
}

// ─── HELPERS ──────────────────────────────────────────────────────────────

Widget _sectionTitle(String label, IconData icon) {
  return Row(
    children: [
      Icon(icon, color: AdminDesign.primary, size: 18),
      const SizedBox(width: 8),
      Text(
        label,
        style: const TextStyle(
          color: AdminDesign.textDark,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
    ],
  );
}

Widget _emptyState(String msg) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.inbox_rounded, color: Colors.white12, size: 56),
        const SizedBox(height: 12),
        Text(msg,
            style: const TextStyle(color: AdminDesign.textMuted, fontSize: 14)),
      ],
    ),
  );
}

// ─── NAV ITEM MODEL ───────────────────────────────────────────────────────
class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}