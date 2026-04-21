import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../design/client/client_design.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'promo_detail_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'profile_screen.dart';
import 'favorites_screen.dart';
import 'chatbot_screen.dart';
import 'alerts_screen.dart';
import 'live_stream_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

Map<String, String> favorites = {};

class _HomeScreenState extends State<HomeScreen> {
  int selectedCategory = 0;
  Map? selectedPromo;
  Set<String> activeLiveMerchantIds = {};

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
    loadPromosOnMap();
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
      loadPromosOnMap();
      listenToLives();
    }
  }

  void listenToLives() {
    FirebaseFirestore.instance
        .collection('live_chats')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      setState(() {
        activeLiveMerchantIds = snapshot.docs.map((doc) => doc.id.replaceFirst('live_', '')).toSet();
      });
      loadPromosOnMap();
    });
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

  void loadPromosOnMap() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('promos')
        .where('status', isEqualTo: 'approved')
        .get();

    List<Marker> markers = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();
      data['id'] = doc.id;
      
      if (data['lat'] == null || data['lng'] == null) continue;
      
      // Filter by Category
      if (selectedCategory != 0 &&
          data['category'] != categories[selectedCategory]) continue;
          
      // Filter by Search Query
      if (searchQuery.isNotEmpty) {
        bool matches = (data['title'] ?? '').toLowerCase().contains(searchQuery.toLowerCase()) ||
                      (data['description'] ?? '').toLowerCase().contains(searchQuery.toLowerCase());
        if (!matches) continue;
      }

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

      data['distance'] = (distance / 1000).toStringAsFixed(1);

      markers.add(
        Marker(
          point: point,
          width: 56,
          height: 56,
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedPromo = data;
              });
            },
            child: _AnimatedMarker(
              icon: getIconByCategory(data['category']),
              isLive: activeLiveMerchantIds.contains(data['businessId']),
            ),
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
      body: IndexedStack(
        index: currentIndex,
        children: [
          _buildHomeView(),
          _buildLivesView(),
          FavoritesScreen(),
          ChatbotScreen(),
          AlertsScreen(),
          ProfileScreen(),
        ],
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
            navItem(Icons.live_tv_rounded, 'Lives', 1, context),
            navItem(Icons.favorite_rounded, 'Favoris', 2, context),
            navItem(Icons.smart_toy_rounded, 'IA', 3, context),
            navItem(Icons.notifications_rounded, 'Alertes', 4, context),
            navItem(Icons.person_rounded, 'Profil', 5, context),
          ],
        ),
      ),
    );
  }

  Widget _buildLivesView() {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              "Diffusions en Direct",
              style: TextStyle(
                color: ClientDesign.textDark,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('live_chats')
                  .where('status', isEqualTo: 'active')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.videocam_off_rounded, size: 64, color: ClientDesign.textMuted.withOpacity(0.5)),
                        const SizedBox(height: 16),
                        Text("Aucun live en cours", style: TextStyle(color: ClientDesign.textMuted)),
                      ],
                    ),
                  );
                }

                final docs = snapshot.data!.docs;
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    final String merchantName = data['merchantName'] ?? "Commerce";
                    final String channelId = docs[i].id;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: ClientDesign.primary.withOpacity(0.1),
                                child: Icon(Icons.store, color: ClientDesign.primary, size: 30),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.videocam, color: Colors.white, size: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  merchantName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 6),
                                    const Text("EN DIRECT", style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LiveStreamScreen(
                                  channelName: channelId,
                                  isBroadcaster: false,
                                  merchantName: merchantName,
                                ),
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text("Rejoindre"),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeView() {
    return SafeArea(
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
                  loadPromosOnMap();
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
                        loadPromosOnMap();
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
                            tileProvider: CancellableNetworkTileProvider(),
                            userAgentPackageName: 'com.investra.app',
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
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        selectedPromo!['title'] ?? 'Promotion',
                                        style: TextStyle(
                                          color: ClientDesign.textDark,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => toggleFavorite(selectedPromo!['id'], selectedPromo!['category'] ?? 'promo'),
                                      child: Icon(
                                        favorites.containsKey(selectedPromo!['id'])
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 2),
                                Text(
                                  selectedPromo!['commerceName'] ?? selectedPromo!['category'] ?? '',
                                  style: TextStyle(
                                      color: ClientDesign.textMuted, fontSize: 13),
                                ),
                                SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.location_on,
                                        size: 14, color: ClientDesign.primary),
                                    SizedBox(width: 4),
                                    Text(
                                      "${selectedPromo!['distance']} km",
                                      style: TextStyle(
                                          color: ClientDesign.primary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600),
                                    ),
                                    Spacer(),
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: ClientDesign.primaryLight,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        "-${selectedPromo!['discount']}%",
                                        style: TextStyle(
                                          color: ClientDesign.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 12),
                                if (activeLiveMerchantIds
                                    .contains(selectedPromo!['businessId'])) ...[
                                  ElevatedButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => LiveStreamScreen(
                                          channelName:
                                              "live_${selectedPromo!['businessId']}",
                                          isBroadcaster: false,
                                          merchantName:
                                              selectedPromo!['businessName'] ??
                                                  "Commerce",
                                        ),
                                      ),
                                    ),
                                    icon: Icon(Icons.live_tv, size: 16),
                                    label: Text("VOIR LE DIRECT",
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      foregroundColor: Colors.white,
                                      minimumSize: Size(double.infinity, 40),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      elevation: 0,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                ],
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) => PromoDetailScreen(
                                                  promo: selectedPromo!)),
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
                                              vertical: 12),
                                        ),
                                        child: Text('Voir Détails',
                                            style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    OutlinedButton(
                                      onPressed: () => openMap(
                                        selectedPromo!['lat'],
                                        selectedPromo!['lng'],
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: ClientDesign.primary,
                                        side: BorderSide(
                                            color: ClientDesign.primary),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        padding: EdgeInsets.symmetric(
                                            vertical: 12, horizontal: 16),
                                      ),
                                      child:
                                          Icon(Icons.directions_rounded, size: 20),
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
              onTap: () async {
                await Navigator.push(
                  context, 
                  MaterialPageRoute(builder: (_) => PromoDetailScreen(promo: p))
                );
                loadFavorites();
              },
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
                            Positioned(
                              top: 16,
                              left: 16,
                              child: GestureDetector(
                                onTap: () => toggleFavorite(p['id'], p['category'] ?? 'promo'),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: ClientDesign.white.withOpacity(0.9),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.1),
                                        blurRadius: 8,
                                      )
                                    ],
                                  ),
                                  child: Icon(
                                    favorites.containsKey(p['id'])
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: Colors.red,
                                    size: 18,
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

  Widget _buildLiveSection() {
    final List<Map<String, String>> liveMerchants = [
      {"name": "Zara", "id": "zara_live", "color": "0xFF000000"},
      {"name": "Nike", "id": "nike_live", "color": "0xFFE11D48"},
      {"name": "Café Joy", "id": "cafe_live", "color": "0xFFF59E0B"},
      {"name": "Tech Hub", "id": "tech_live", "color": "0xFF2563EB"},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'En Direct',
              style: TextStyle(
                color: ClientDesign.textDark,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'LIVE',
                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: liveMerchants.length,
            itemBuilder: (context, i) {
              final merchant = liveMerchants[i];
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LiveStreamScreen(
                      channelName: merchant['id']!,
                      isBroadcaster: false,
                      merchantName: merchant['name']!,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF6B6B), Color(0xFFFF8E53)],
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 28,
                            backgroundColor: Color(int.parse(merchant['color']!)),
                            child: Text(
                              merchant['name']![0],
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        merchant['name']!,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: ClientDesign.textDark),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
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
  final bool isLive;
  const _AnimatedMarker({required this.icon, this.isLive = false});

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
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Transform.scale(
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
            ),
            if (widget.isLive)
              Positioned(
                top: -8,
                right: -10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 4,
                      )
                    ],
                  ),
                  child: const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
