import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../design/client/client_design.dart';
import 'promo_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Center(child: Text('Veuillez vous connecter'));

    return Scaffold(
      backgroundColor: ClientDesign.primaryFaint,
      appBar: AppBar(
        title: Text(
          "Mes Favoris",
          style: TextStyle(
            color: ClientDesign.textDark,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('favorites')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: ClientDesign.primary));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _EmptyFavorites();
          }

          final favItems = snapshot.data!.docs;

          return ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            itemCount: favItems.length,
            itemBuilder: (context, index) {
              final favData = favItems[index].data() as Map<String, dynamic>;
              final itemId = favData['itemId'];

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('promos').doc(itemId).get(),
                builder: (context, promoSnapshot) {
                  if (!promoSnapshot.hasData || !promoSnapshot.data!.exists) {
                    // Try searching by title if ID doesn't match (fallback for legacy data)
                    return _LegacyFavoriteCard(itemId: itemId);
                  }

                  final promo = promoSnapshot.data!.data() as Map<String, dynamic>;
                  promo['id'] = promoSnapshot.data!.id;

                  return _FavoritePromoCard(promo: promo);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _FavoritePromoCard extends StatelessWidget {
  final Map<String, dynamic> promo;
  const _FavoritePromoCard({required this.promo});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PromoDetailScreen(promo: promo)),
      ),
      child: Container(
        margin: EdgeInsets.only(bottom: 16),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ClientDesign.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: ClientDesign.primary.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: ClientDesign.primaryLight,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: Text(
                  _getEmoji(promo['category']),
                  style: TextStyle(fontSize: 32),
                ),
              ),
            ),
            SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    promo['title'] ?? 'Promotion',
                    style: TextStyle(
                      color: ClientDesign.textDark,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    promo['commerceName'] ?? promo['category'] ?? '',
                    style: TextStyle(color: ClientDesign.textMuted, fontSize: 13),
                  ),
                  SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: ClientDesign.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              "-${promo['discount']}%",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.favorite, color: Colors.red, size: 20),
                            onPressed: () async {
                              final user = FirebaseAuth.instance.currentUser;
                              if (user == null) return;
                              final snapshot = await FirebaseFirestore.instance
                                  .collection('favorites')
                                  .where('userId', isEqualTo: user.uid)
                                  .where('itemId', isEqualTo: promo['id'])
                                  .get();
                              for (var doc in snapshot.docs) {
                                await doc.reference.delete();
                              }
                            },
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 14, color: ClientDesign.textMuted),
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

  String _getEmoji(String? cat) {
    switch (cat?.toLowerCase()) {
      case 'food': case 'resto': return '🍕';
      case 'café': return '☕';
      case 'mode': case 'vetement': return '👗';
      case 'beauté': return '💄';
      default: return '🎁';
    }
  }
}

class _LegacyFavoriteCard extends StatelessWidget {
  final String itemId;
  const _LegacyFavoriteCard({required this.itemId});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ClientDesign.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ClientDesign.border),
      ),
      child: ListTile(
        leading: Icon(Icons.store, color: ClientDesign.primary),
        title: Text(itemId, style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("Commerce favori"),
        trailing: Icon(Icons.favorite, color: Colors.red),
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 80, color: ClientDesign.textMuted.withOpacity(0.3)),
          SizedBox(height: 16),
          Text(
            "Aucun favori pour le moment",
            style: TextStyle(
              color: ClientDesign.textMuted,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "Ajoutez des promos à vos favoris\npour les retrouver ici !",
            textAlign: TextAlign.center,
            style: TextStyle(color: ClientDesign.textMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
