import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../design/client/client_design.dart';

class PromoDetailScreen extends StatefulWidget {
  final Map promo;

  const PromoDetailScreen({super.key, required this.promo});

  @override
  State<PromoDetailScreen> createState() => _PromoDetailScreenState();
}

class _PromoDetailScreenState extends State<PromoDetailScreen> {
  bool isFav = false;
  String promoId = "";

  @override
  void initState() {
    super.initState();
    promoId = widget.promo['id'] ?? "";
    checkIfFavorite();
  }

  void checkIfFavorite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userId = user.uid;

    final snapshot = await FirebaseFirestore.instance
        .collection('favorites')
        .where('userId', isEqualTo: userId)
        .where('itemId', isEqualTo: promoId)
        .get();

    if (snapshot.docs.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        isFav = true;
      });
    }
  }

  void toggleFav() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userId = user.uid;
    final favRef = FirebaseFirestore.instance.collection('favorites');

    if (isFav) {
      final snapshot = await favRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: promoId)
          .get();
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
      setState(() => isFav = false);
    } else {
      await favRef.add({
        'userId': userId,
        'itemId': promoId,
        'type': widget.promo['category'] ?? 'promo',
        'createdAt': FieldValue.serverTimestamp(),
      });
      setState(() => isFav = true);
    }
  }

  void openMap(double lat, double lng) async {
    final Uri url = Uri.parse(
      "https://www.google.com/maps/search/?api=1&query=$lat,$lng",
    );
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw 'Could not open map';
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.promo['title'] ?? "Offre Exceptionnelle";
    final desc = widget.promo['description'] ?? "Aucune description fournie.";
    final discount = widget.promo['discount'] ?? 0;
    final code = widget.promo['code'] ?? "AUCUN";
    final conditions = widget.promo['conditions'] ?? "Voir conditions en magasin.";
    final commerce = widget.promo['commerceName'] ?? "Commerce Partenaire";
    final lat = (widget.promo['lat'] as num?)?.toDouble() ?? 0.0;
    final lng = (widget.promo['lng'] as num?)?.toDouble() ?? 0.0;
    final distance = widget.promo['distance'] ?? "--";
    final category = (widget.promo['category'] ?? "Promotion").toString().toUpperCase();

    return Scaffold(
      backgroundColor: ClientDesign.primaryFaint,
      body: CustomScrollView(
        slivers: [
          /// 🎨 SLIVER APP BAR (HERO HEADER)
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            stretch: true,
            backgroundColor: ClientDesign.primary,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    color: Colors.white.withOpacity(0.2),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      color: Colors.white.withOpacity(0.2),
                      child: IconButton(
                        icon: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: Colors.white),
                        onPressed: toggleFav,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  /// Gradient & Decoration
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          ClientDesign.primary,
                          ClientDesign.accentOrange,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: -50,
                    top: -50,
                    child: CircleAvatar(
                      radius: 120,
                      backgroundColor: Colors.white.withOpacity(0.1),
                    ),
                  ),
                  Positioned(
                    left: -30,
                    bottom: 40,
                    child: CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.white.withOpacity(0.05),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                          ),
                          child: const Icon(Icons.local_offer_rounded, color: Colors.white, size: 64),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "-$discount% DE RÉDUCTION",
                            style: const TextStyle(
                              color: ClientDesign.primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          /// 📝 CONTENT
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: ClientDesign.primaryFaint,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Category & Distance
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: ClientDesign.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          category,
                          style: const TextStyle(
                            color: ClientDesign.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.location_on, color: ClientDesign.primary, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            "$distance km de vous",
                            style: const TextStyle(
                              color: ClientDesign.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  /// Title
                  Text(
                    title,
                    style: const TextStyle(
                      color: ClientDesign.textDark,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),

                  /// Commerce Info
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: ClientDesign.primary.withOpacity(0.1),
                        child: const Icon(Icons.storefront_rounded, color: ClientDesign.primary, size: 14),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        commerce,
                        style: const TextStyle(
                          color: ClientDesign.textMuted,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  /// Description Section
                  const Text(
                    "À propos de l'offre",
                    style: TextStyle(
                      color: ClientDesign.textDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    desc,
                    style: const TextStyle(
                      color: ClientDesign.textMuted,
                      fontSize: 15,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 32),

                  /// Coupon Card
                  _buildCouponCard(code),

                  const SizedBox(height: 32),

                  /// Conditions
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ClientDesign.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.info_outline, color: ClientDesign.primary, size: 20),
                            SizedBox(width: 8),
                            Text(
                              "Conditions d'utilisation",
                              style: TextStyle(
                                color: ClientDesign.textDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          conditions,
                          style: const TextStyle(
                            color: ClientDesign.textMuted,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  /// Map Navigation Button
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ClientDesign.white,
                      foregroundColor: ClientDesign.primary,
                      minimumSize: const Size(double.infinity, 60),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: ClientDesign.primary, width: 2),
                      ),
                    ),
                    onPressed: () => openMap(lat, lng),
                    icon: const Icon(Icons.directions_rounded),
                    label: const Text(
                      "OUVRIR DANS GOOGLE MAPS",
                      style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5),
                    ),
                  ),

                  const SizedBox(height: 12),

                  /// Main Action Button
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: ClientDesign.primary.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ClientDesign.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 64),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Code promo prêt à être utilisé !')),
                        );
                      },
                      child: const Text(
                        "UTILISER MON COUPON",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCouponCard(String code) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ClientDesign.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Stack(
        children: [
          /// Dotted Line Divider
          Positioned(
            left: -10,
            top: 50,
            bottom: 50,
            child: _buildHalfCircle(true),
          ),
          Positioned(
            right: -10,
            top: 50,
            bottom: 50,
            child: _buildHalfCircle(false),
          ),
          
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
            child: Column(
              children: [
                const Text(
                  "VOTRE CODE PROMO",
                  style: TextStyle(
                    color: ClientDesign.textMuted,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    color: ClientDesign.primaryFaint,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ClientDesign.primary.withOpacity(0.3), style: BorderStyle.solid),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        code,
                        style: const TextStyle(
                          color: ClientDesign.primary,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.copy_rounded, color: ClientDesign.primary, size: 24),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Présentez ce code lors de votre passage en caisse",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: ClientDesign.textMuted,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHalfCircle(bool isLeft) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: ClientDesign.primaryFaint,
        shape: BoxShape.circle,
      ),
    );
  }
}