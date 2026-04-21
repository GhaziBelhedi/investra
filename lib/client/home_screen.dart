import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../design/client/client_design.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'promo_detail_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

Map<String, String> favorites = {};

class _HomeScreenState extends State<HomeScreen> {
  int selectedCategory = 0;
  Map? selectedPromo;

  List<String> categories = ['Tous'];
  String searchQuery = '';
  int currentIndex = 0;
  String _userName = 'Client';
  List<Map<String, dynamic>> _firestoreCategories = [];

  LatLng center = LatLng(35.0382, 9.4849);

  List<Marker> firestoreMarkers = [];
  List<Map<String, dynamic>> aiList = [];

  @override
  void initState() {
    super.initState();
    _loadUserData();
    loadAI();
    loadFavorites();
    loadCategories();
    getLocation();
    loadEntreprises();
  }

  void _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists && doc.data()?['name'] != null) {
        setState(() => _userName = doc.data()!['name']);
      }
    }
  }

  void loadAI() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('promos')
        .where('status', isEqualTo: 'approved')
        .get();

    List<Map<String, dynamic>> temp = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (data['lat'] == null || data['lng'] == null) continue;

      double dist = Geolocator.distanceBetween(
        center.latitude,
        center.longitude,
        data['lat'],
        data['lng'],
      );

      data['distance'] = dist;
      temp.add(data);
    }

    temp.sort((a, b) => a['distance'].compareTo(b['distance']));

    setState(() {
      aiList = temp.take(4).toList();
    });
  }

  void getLocation() async {
    final permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      final pos = await Geolocator.getCurrentPosition();
      setState(() => center = LatLng(pos.latitude, pos.longitude));
      loadAI();
      loadEntreprises();
    }
  }

  void loadCategories() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('categories')
        .orderBy('order')
        .get();

    List<Map<String, dynamic>> cats = [];
    cats.add({'label': 'Tous', 'key': 'tous', 'emoji': '', 'icon': 'shopping_bag'});

    for (var doc in snapshot.docs) {
      cats.add({
        ...doc.data(),
        'id': doc.id,
      });
    }

    setState(() {
      _firestoreCategories = cats;
      categories = cats.map((e) => e['label'] as String).toList();
    });
  }

  void loadEntreprises() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'entreprise')
        .where('status', isEqualTo: 'active')
        .get();

    List<Marker> markers = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (data['lat'] == null || data['lng'] == null) continue;
      if (selectedCategory != 0 &&
          data['cat'] != categories[selectedCategory]) continue;
      if (searchQuery.isNotEmpty &&
          !(data['commerceName'] ?? '')
              .toLowerCase()
              .contains(searchQuery.toLowerCase())) continue;

      LatLng point = LatLng(
        (data['lat'] as num).toDouble(),
        (data['lng'] as num).toDouble(),
      );

      double distance = Geolocator.distanceBetween(
        center.latitude,
        center.longitude,
        point.latitude,
        point.longitude,
      );

      markers.add(
        Marker(
          point: point,
          width: 56,
          height: 56,
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedPromo = {
                  'name': data['commerceName'],
                  'desc': data['cat'],
                  'lat': point.latitude,
                  'lng': point.longitude,
                  'distance': (distance / 1000).toStringAsFixed(2),
                };
              });
            },
            child: _AnimatedMarker(icon: getIconByCategory(data['cat'])),
          ),
        ),
      );
    }

    setState(() => firestoreMarkers = markers);
  }

  void openMap(double lat, double lng) async {
    final Uri url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw 'Could not open map';
    }
  }

  void toggleFavorite(String itemId, String type) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userId = user.uid;
    final favRef = FirebaseFirestore.instance.collection('favorites');

    if (favorites.containsKey(itemId)) {
      final snapshot = await favRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .get();
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
      setState(() => favorites.remove(itemId));
    } else {
      await favRef.add({'userId': userId, 'itemId': itemId, 'type': type});
      setState(() => favorites[itemId] = type);
    }
  }

  void loadFavorites() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userId = user.uid;
    final snapshot = await FirebaseFirestore.instance
        .collection('favorites')
        .where('userId', isEqualTo: userId)
        .get();

    setState(() {
      favorites = {for (var doc in snapshot.docs) doc['itemId']: doc['type']};
    });
  }

  IconData getIconByCategory(String? cat) {
    switch (cat?.toLowerCase()) {
      case 'café':      return Icons.coffee;
      case 'resto':     return Icons.restaurant;
      case 'vetement':  return Icons.checkroom;
      case 'reparation':return Icons.build;
      case 'publinet':  return Icons.computer;
      case 'librairie': return Icons.menu_book;
      default:          return Icons.store;
    }
  }

  Widget navItem(IconData icon, String label, int index, BuildContext context) {
    bool isActive = currentIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() => currentIndex = index);
        if (index == 4) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProfileScreen()),
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: Duration(milliseconds: 200),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isActive ? ClientDesign.primaryLight : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: isActive ? ClientDesign.primary : ClientDesign.textMuted,
              size: 22,
            ),
          ),
          SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isActive ? ClientDesign.primary : ClientDesign.textMuted,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClientDesign.primaryFaint,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: 20),
          children: [
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonjour, $_userName',
                      style: TextStyle(
                        color: ClientDesign.textDark,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Trouvez les meilleures offres !',
                      style: TextStyle(
                        color: ClientDesign.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: ClientDesign.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: ClientDesign.primary.withOpacity(0.1),
                        blurRadius: 10,
                      )
                    ],
                  ),
                  child: CircleAvatar(
                    backgroundColor: ClientDesign.primaryLight,
                    child: Icon(Icons.person, color: ClientDesign.primary),
                  ),
                ),
              ],
            ),
            SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: ClientDesign.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: ClientDesign.primary.withOpacity(0.08),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  )
                ],
              ),
              child: TextField(
                onChanged: (v) {
                  setState(() => searchQuery = v);
                  loadEntreprises();
                },
                decoration: InputDecoration(
                  hintText: 'Rechercher un commerce...',
                  hintStyle: TextStyle(color: ClientDesign.textMuted, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded, color: ClientDesign.primary),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                ),
              ),
            ),
            SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                itemBuilder: (context, i) {
                  bool isSel = selectedCategory == i;
                  return Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: ChoiceChip(
                      label: Text(categories[i]),
                      selected: isSel,
                      onSelected: (s) {
                        setState(() => selectedCategory = i);
                        loadEntreprises();
                      },
                      labelStyle: TextStyle(
                        color: isSel ? ClientDesign.white : ClientDesign.textDark,
                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                      ),
                      backgroundColor: ClientDesign.white,
                      selectedColor: ClientDesign.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      side: BorderSide(
                        color: isSel ? ClientDesign.primary : ClientDesign.border,
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 24),
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: ClientDesign.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: GestureDetector(
                  onTap: () => setState(() => selectedPromo = null),
                  child: Stack(
                    children: [
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: 14,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: center,
                                width: 36,
                                height: 36,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Color(0xFF1D4ED8), 
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: ClientDesign.white, width: 2.5),
                                  ),
                                  child: Icon(Icons.my_location,
                                      color: ClientDesign.white, size: 16),
                                ),
                              ),
                              ...firestoreMarkers,
                            ],
                          ),
                        ],
                      ),
                      if (selectedPromo != null)
                        Positioned(
                          bottom: 12,
                          left: 12,
                          right: 12,
                          child: Container(
                            padding: EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: ClientDesign.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: ClientDesign.border),
                              boxShadow: [
                                BoxShadow(
                                  color: ClientDesign.primary.withOpacity(0.10),
                                  blurRadius: 16,
                                  offset: Offset(0, 4),
                                )
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedPromo!['name'],
                                  style: TextStyle(
                                    color: ClientDesign.textDark,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  selectedPromo!['desc'] ?? '',
                                  style: TextStyle(
                                      color: ClientDesign.textMuted, fontSize: 12),
                                ),
                                SizedBox(height: 3),
                                Row(
                                  children: [
                                    Icon(Icons.location_on,
                                        size: 12, color: ClientDesign.primary),
                                    SizedBox(width: 3),
                                    Text(
                                      "${selectedPromo!['distance']} km",
                                      style: TextStyle(
                                          color: ClientDesign.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => openMap(
                                          selectedPromo!['lat'],
                                          selectedPromo!['lng'],
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: ClientDesign.primary,
                                          foregroundColor: ClientDesign.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          padding: EdgeInsets.symmetric(
                                              vertical: 10),
                                        ),
                                        child: Text('Aller',
                                            style:
                                                TextStyle(fontSize: 13)),
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade50,
                                        borderRadius:
                                            BorderRadius.circular(12),
                                        border: Border.all(
                                            color: Colors.red.shade100),
                                      ),
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        onPressed: () => toggleFavorite(
                                          selectedPromo!['name'],
                                          'entreprise',
                                        ),
                                        icon: Icon(
                                          favorites.containsKey(
                                                  selectedPromo!['name'])
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: Colors.red,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 24),
            Text(
              'Promos à proximité',
              style: TextStyle(
                color: ClientDesign.textDark,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 16),
            buildPromosList(),
            SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        height: 72,
        decoration: BoxDecoration(
          color: ClientDesign.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: ClientDesign.primary.withOpacity(0.15),
              blurRadius: 25,
              offset: const Offset(0, 8),
            )
          ],
          border: Border.all(color: ClientDesign.border.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            navItem(Icons.home_rounded, 'Accueil', 0, context),
            navItem(Icons.favorite_rounded, 'Favoris', 1, context),
            navItem(Icons.smart_toy_rounded, 'IA', 2, context),
            navItem(Icons.notifications_rounded, 'Alertes', 3, context),
            navItem(Icons.person_rounded, 'Profil', 4, context),
          ],
        ),
      ),
    );
  }

  Widget buildPromosList() {
    Query query = FirebaseFirestore.instance
        .collection('promos')
        .where('status', isEqualTo: 'approved');

    if (selectedCategory != 0) {
      query = query.where('category', isEqualTo: categories[selectedCategory]);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator());
        if (!snapshot.hasData) return Center(child: Text('Erreur de chargement'));
        
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return Center(child: Text('Aucune promotion disponible'));

        List<Map<String, dynamic>> promos = docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          
          if (data['lat'] != null && data['lng'] != null) {
            data['distance'] = Geolocator.distanceBetween(
              center.latitude,
              center.longitude,
              (data['lat'] as num).toDouble(),
              (data['lng'] as num).toDouble(),
            );
          } else {
            data['distance'] = 999999.0;
          }
          return data;
        }).toList();

        if (searchQuery.isNotEmpty) {
          promos = promos.where((p) => 
            (p['title'] ?? '').toLowerCase().contains(searchQuery.toLowerCase()) ||
            (p['description'] ?? '').toLowerCase().contains(searchQuery.toLowerCase())
          ).toList();
        }

        promos.sort((a, b) => a['distance'].compareTo(b['distance']));

        return Column(
          children: promos.map((p) {
            final bannerColor = _categoryColor(p['category']);
            return GestureDetector(
              onTap: () => Navigator.push(
                context, 
                MaterialPageRoute(builder: (_) => PromoDetailScreen(promo: p))
              ),
              child: Container(
                margin: EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: ClientDesign.white,
                  boxShadow: [
                    BoxShadow(
                      color: ClientDesign.primary.withOpacity(0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 140,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Container(color: bannerColor),
                            const Center(
                              child: Icon(Icons.star, size: 48, color: Colors.white),
                            ),
                            Positioned(
                              top: 16,
                              right: 16,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: ClientDesign.primary,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: ClientDesign.primary.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    )
                                  ],
                                ),
                                child: Text(
                                  "-${p['discount']}%",
                                  style: const TextStyle(
                                    color: ClientDesign.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    p['title'] ?? '',
                                    style: const TextStyle(
                                      color: ClientDesign.textDark,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17,
                                      letterSpacing: -0.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded, size: 14, color: ClientDesign.primary),
                                    const SizedBox(width: 4),
                                    Text(
                                      "${(p['distance'] / 1000).toStringAsFixed(1)} km",
                                      style: const TextStyle(
                                          color: ClientDesign.primary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              p['description'] ?? '',
                              style: const TextStyle(
                                  color: ClientDesign.textMuted, fontSize: 13, height: 1.4),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _Tag(
                                    label: (p['category'] ?? 'Promo').toString().toUpperCase(),
                                    bg: ClientDesign.primaryLight,
                                    fg: ClientDesign.primary),
                                const SizedBox(width: 10),
                                const _Tag(
                                  label: 'OFFRE LIMITEE',
                                  bg: Color(0xFFFFF1F2),
                                  fg: Color(0xFFE11D48),
                                  borderColor: Color(0xFFFECDD3),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Color _categoryColor(String? cat) {
    switch ((cat ?? '').toLowerCase()) {
      case 'food':
      case 'resto':    return Color(0xFFFFF7ED); 
      case 'café':     return Color(0xFFFFF8E1); 
      case 'mode':
      case 'vetement': return ClientDesign.primaryLight;
      case 'beauté':   return Color(0xFFFDF2F8); 
      default:         return Color(0xFFF0F9FF); 
    }
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color bg, fg;
  final Color? borderColor;

  const _Tag({
    required this.label,
    required this.bg,
    required this.fg,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? bg),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: fg, fontSize: 11, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _AnimatedMarker extends StatefulWidget {
  final IconData icon;
  const _AnimatedMarker({required this.icon});

  @override
  State<_AnimatedMarker> createState() => _AnimatedMarkerState();
}

class _AnimatedMarkerState extends State<_AnimatedMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, child) {
        return Transform.scale(
          scale: 1 + controller.value * 0.25,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ClientDesign.primary,
                  border: Border.all(color: ClientDesign.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: ClientDesign.primary.withOpacity(
                          0.35 + controller.value * 0.25),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(widget.icon, color: ClientDesign.white, size: 18),
              ),
              Container(
                width: 0,
                height: 0,
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                        width: 5, color: Colors.transparent),
                    right: BorderSide(
                        width: 5, color: Colors.transparent),
                    top: BorderSide(width: 7, color: ClientDesign.primary),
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
