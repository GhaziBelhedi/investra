import 'package:flutter/material.dart';
import '../design/admin/admin_design.dart';

import 'package:cloud_firestore/cloud_firestore.dart';


/// Available icons for categories
const List<_IconOption> _iconOptions = [
  _IconOption(Icons.coffee,          'café',       'coffee'),
  _IconOption(Icons.restaurant,      'resto',      'restaurant'),
  _IconOption(Icons.checkroom,       'vetement',   'checkroom'),
  _IconOption(Icons.build,           'reparation', 'build'),
  _IconOption(Icons.computer,        'publinet',   'computer'),
  _IconOption(Icons.menu_book,       'librairie',  'menu_book'),
  _IconOption(Icons.local_pharmacy,  'pharmacie',  'local_pharmacy'),
  _IconOption(Icons.directions_car,  'auto',       'directions_car'),
  _IconOption(Icons.sports_soccer,   'sport',      'sports_soccer'),
  _IconOption(Icons.shopping_bag,    'shopping',   'shopping_bag'),
  _IconOption(Icons.local_grocery_store, 'epicerie', 'local_grocery_store'),
  _IconOption(Icons.spa,             'beauté',     'spa'),
  _IconOption(Icons.electrical_services, 'electronique', 'electrical_services'),
  _IconOption(Icons.pets,            'animaux',    'pets'),
  _IconOption(Icons.theater_comedy,  'loisirs',    'theater_comedy'),
];

/// Available accent colors
const List<Color> _colorOptions = [
  Color(0xFF7C3AED), // violet
  Color(0xFF6366F1), // indigo
  Color(0xFF10B981), // green
  Color(0xFFF59E0B), // amber
  Color(0xFFEF4444), // red
  Color(0xFF3B82F6), // blue
  Color(0xFFEC4899), // pink
  Color(0xFF14B8A6), // teal
  Color(0xFFF97316), // orange
  Color(0xFF8B5CF6), // purple
];

// ─── SCREEN ────────────────────────────────────────────────────────────────
class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminDesign.bg,
      appBar: AppBar(
        backgroundColor: AdminDesign.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AdminDesign.textDark, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Gérer les catégories',
          style: TextStyle(
              color: AdminDesign.textDark, fontWeight: FontWeight.w700, fontSize: 17),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () => _showCategoryDialog(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AdminDesign.primary, AdminDesign.primarySoft],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.add_rounded, color: AdminDesign.white, size: 18),
                    SizedBox(width: 4),
                    Text('Ajouter',
                        style: TextStyle(color: AdminDesign.white, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('categories')
            .orderBy('order')
            .snapshots(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: AdminDesign.primary));
          }

          if (!snap.hasData || snap.data!.docs.isEmpty) {
            return _EmptyCategories(
              onAdd: () => _showCategoryDialog(context),
            );
          }

          final docs = snap.data!.docs;

          return Column(
            children: [
              // Header count
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    const Icon(Icons.category_rounded,
                        color: AdminDesign.primary, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      '${docs.length} catégorie${docs.length > 1 ? 's' : ''}',
                      style: const TextStyle(
                          color: AdminDesign.textDark,
                          fontSize: 15,
                          fontWeight: FontWeight.w800),
                    ),
                    const Spacer(),
                    Text(
                      'Utilisées dans l\'inscription',
                      style: const TextStyle(
                          color: AdminDesign.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  itemCount: docs.length,
                  onReorder: (oldIndex, newIndex) =>
                      _onReorder(docs, oldIndex, newIndex),
                  itemBuilder: (_, i) {
                    final doc = docs[i];
                    final data = doc.data() as Map<String, dynamic>;
                    return _CategoryTile(
                      key: ValueKey(doc.id),
                      doc: doc,
                      data: data,
                      onEdit: () =>
                          _showCategoryDialog(context, doc: doc, data: data),
                      onDelete: () => _confirmDelete(context, doc),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── REORDER ────────────────────────────────────────────────────────────
  void _onReorder(List<QueryDocumentSnapshot> docs, int oldIndex,
      int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final doc = docs.removeAt(oldIndex);
    docs.insert(newIndex, doc);

    // Update orders in batch
    final batch = FirebaseFirestore.instance.batch();
    for (int i = 0; i < docs.length; i++) {
      batch.update(docs[i].reference, {'order': i});
    }
    await batch.commit();
  }

  // ── DELETE CONFIRM ─────────────────────────────────────────────────────
  void _confirmDelete(
      BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AdminDesign.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer la catégorie',
            style: TextStyle(color: AdminDesign.textDark, fontSize: 17, fontWeight: FontWeight.bold)),
        content: Text(
          'Voulez-vous supprimer "${data['label']}" ?\n'
          'Les entreprises de cette catégorie ne seront pas affectées.',
          style: const TextStyle(color: AdminDesign.textMuted, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler',
                style: TextStyle(color: AdminDesign.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await doc.reference.delete();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Catégorie supprimée.'),
                    backgroundColor: AdminDesign.red,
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

  // ── ADD / EDIT DIALOG ──────────────────────────────────────────────────
  void _showCategoryDialog(BuildContext context,
      {QueryDocumentSnapshot? doc, Map<String, dynamic>? data}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryFormSheet(doc: doc, data: data),
    );
  }
}

// ─── CATEGORY TILE ─────────────────────────────────────────────────────────
class _CategoryTile extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  final Map<String, dynamic> data;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CategoryTile({
    super.key,
    required this.doc,
    required this.data,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final color = _colorFromHex(data['color'] as String? ?? '#7C3AED');
    final icon = _iconFromKey(data['icon'] as String? ?? 'store');
    final label = data['label'] as String? ?? '';
    final emoji = data['emoji'] as String? ?? '';
    final businesses = data['businessCount'] as int? ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AdminDesign.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AdminDesign.shadow,
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Center(
            child: emoji.isNotEmpty
                ? Text(emoji, style: const TextStyle(fontSize: 22))
                : Icon(icon, color: color, size: 24),
          ),
        ),
        title: Text(
          label,
          style: const TextStyle(
              color: AdminDesign.textDark, fontWeight: FontWeight.w700, fontSize: 15),
        ),
        subtitle: Text(
          '$businesses entreprise${businesses > 1 ? 's' : ''}',
          style: const TextStyle(color: AdminDesign.textMuted, fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Color dot
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                  color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            // Drag handle
            const Icon(Icons.drag_handle_rounded,
                color: AdminDesign.textMuted, size: 22),
            const SizedBox(width: 4),
            // Menu
            PopupMenuButton<String>(
              color: AdminDesign.surface,
              icon: const Icon(Icons.more_vert,
                  color: AdminDesign.textMuted, size: 20),
              onSelected: (val) {
                if (val == 'edit') onEdit();
                if (val == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                _menuItem('edit', 'Modifier', Icons.edit_outlined),
                _menuItem('delete', 'Supprimer',
                    Icons.delete_outline_rounded,
                    color: AdminDesign.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String value, String label, IconData icon,
      {Color color = Colors.white70}) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: color, fontSize: 13)),
        ],
      ),
    );
  }
}

// ─── FORM BOTTOM SHEET ─────────────────────────────────────────────────────
class _CategoryFormSheet extends StatefulWidget {
  final QueryDocumentSnapshot? doc;
  final Map<String, dynamic>? data;

  const _CategoryFormSheet({this.doc, this.data});

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  late TextEditingController _labelCtrl;
  late TextEditingController _emojiCtrl;
  String _selectedIcon = 'coffee';
  Color _selectedColor = AdminDesign.primary;
  bool _isSaving = false;

  bool get _isEdit => widget.doc != null;

  @override
  void initState() {
    super.initState();
    final d = widget.data;
    _labelCtrl =
        TextEditingController(text: d?['label'] as String? ?? '');
    _emojiCtrl =
        TextEditingController(text: d?['emoji'] as String? ?? '');
    _selectedIcon = d?['icon'] as String? ?? 'coffee';
    _selectedColor =
        _colorFromHex(d?['color'] as String? ?? '#7C3AED');
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _emojiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottom),
      decoration: const BoxDecoration(
        color: AdminDesign.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AdminDesign.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              _isEdit ? 'Modifier la catégorie' : 'Nouvelle catégorie',
              style: const TextStyle(
                  color: AdminDesign.textDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 24),

            // Label field
            _label('Nom de la catégorie'),
            const SizedBox(height: 8),
            _textField(
              controller: _labelCtrl,
              hint: 'ex : café, restaurant...',
              icon: Icons.label_outline_rounded,
            ),

            const SizedBox(height: 16),

            // Emoji field
            _label('Emoji (optionnel)'),
            const SizedBox(height: 8),
            _textField(
              controller: _emojiCtrl,
              hint: 'ex : ☕ 🍕 👗',
              icon: Icons.emoji_emotions_outlined,
            ),

            const SizedBox(height: 20),

            // Icon picker
            _label('Icône'),
            const SizedBox(height: 10),
            SizedBox(
              height: 56,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _iconOptions.length,
                itemBuilder: (_, i) {
                  final opt = _iconOptions[i];
                  final selected = _selectedIcon == opt.key;
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _selectedIcon = opt.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 52,
                      height: 52,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? _selectedColor.withOpacity(0.12)
                            : AdminDesign.bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? _selectedColor
                              : AdminDesign.border,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Icon(
                        opt.icon,
                        color: selected
                            ? _selectedColor
                            : AdminDesign.textMuted.withOpacity(0.4),
                        size: 24,
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // Color picker
            _label('Couleur'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _colorOptions.map((c) {
                final selected = _selectedColor.value == c.value;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: AdminDesign.white, width: 3)
                          : null,
                      boxShadow: selected
                          ? [BoxShadow(color: c.withOpacity(0.6), blurRadius: 8)]
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check_rounded,
                            color: AdminDesign.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

            // Preview
            _label('Aperçu'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AdminDesign.bg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _selectedColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: _emojiCtrl.text.isNotEmpty
                          ? Text(_emojiCtrl.text,
                              style: const TextStyle(fontSize: 22))
                          : Icon(_iconFromKey(_selectedIcon),
                              color: _selectedColor, size: 24),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _labelCtrl.text.isEmpty
                            ? 'Nom catégorie'
                            : _labelCtrl.text,
                        style: const TextStyle(
                            color: AdminDesign.textDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _selectedColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _selectedIcon,
                            style: const TextStyle(
                                color: AdminDesign.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Save button
            GestureDetector(
              onTap: _isSaving ? null : _save,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isSaving
                        ? [Colors.grey.shade700, Colors.grey.shade600]
                        : [AdminDesign.primary, AdminDesign.primarySoft],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AdminDesign.primary.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : Text(
                          _isEdit ? 'Enregistrer' : 'Créer la catégorie',
                          style: const TextStyle(
                              color: AdminDesign.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(text,
        style: const TextStyle(
            color: AdminDesign.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5));
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return StatefulBuilder(
      builder: (_, setInner) => Container(
        decoration: BoxDecoration(
          color: AdminDesign.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AdminDesign.border),
        ),
        child: TextField(
          controller: controller,
          onChanged: (_) => setState(() {}), // refresh preview
          style: const TextStyle(color: AdminDesign.textDark, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                const TextStyle(color: AdminDesign.textMuted, fontSize: 13),
            prefixIcon: Icon(icon, color: AdminDesign.textMuted, size: 20),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final label = _labelCtrl.text.trim();
    if (label.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez entrer un nom de catégorie.'),
          backgroundColor: AdminDesign.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final colorHex =
        '#${_selectedColor.value.toRadixString(16).substring(2).toUpperCase()}';

    final payload = {
      'label': label,
      'emoji': _emojiCtrl.text.trim(),
      'icon': _selectedIcon,
      'color': colorHex,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    try {
      if (_isEdit) {
        await widget.doc!.reference.update(payload);
      } else {
        // Get current count for order
        final count = await FirebaseFirestore.instance
            .collection('categories')
            .count()
            .get();
        payload['order'] = count.count ?? 0;
        payload['createdAt'] = FieldValue.serverTimestamp();
        payload['businessCount'] = 0;
        await FirebaseFirestore.instance
            .collection('categories')
            .add(payload);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEdit
                ? '✅ Catégorie modifiée !'
                : '✅ Catégorie créée !'),
            backgroundColor: AdminDesign.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AdminDesign.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

// ─── EMPTY STATE ────────────────────────────────────────────────────────────
class _EmptyCategories extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyCategories({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AdminDesign.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.category_rounded,
                color: AdminDesign.primary, size: 48),
          ),
          const SizedBox(height: 20),
          const Text(
            'Aucune catégorie',
            style: TextStyle(
                color: AdminDesign.textDark,
                fontSize: 18,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            'Créez des catégories pour organiser\nles entreprises de la plateforme.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AdminDesign.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AdminDesign.primary, AdminDesign.primarySoft]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, color: AdminDesign.white, size: 20),
                  SizedBox(width: 8),
                  Text('Créer une catégorie',
                      style: TextStyle(
                          color: AdminDesign.white, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── HELPERS ────────────────────────────────────────────────────────────────

Color _colorFromHex(String hex) {
  try {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  } catch (_) {
    return AdminDesign.primary;
  }
}

IconData _iconFromKey(String key) {
  try {
    return _iconOptions.firstWhere((o) => o.key == key).icon;
  } catch (_) {
    return Icons.store_rounded;
  }
}

class _IconOption {
  final IconData icon;
  final String label;
  final String key;
  const _IconOption(this.icon, this.label, this.key);
}
