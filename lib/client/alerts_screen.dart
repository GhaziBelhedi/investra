import 'package:flutter/material.dart';
import '../design/client/client_design.dart';

class AlertsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClientDesign.primaryFaint,
      appBar: AppBar(
        title: Text(
          "Notifications",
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
      body: ListView(
        padding: EdgeInsets.all(20),
        children: [
          _NotificationItem(
            icon: Icons.local_offer_rounded,
            title: "Nouvelle promo !",
            desc: "Une nouvelle promotion a été ajoutée dans la catégorie Restauration.",
            time: "Il y a 5 min",
            isNew: true,
          ),
          _NotificationItem(
            icon: Icons.favorite_rounded,
            title: "Favori mis à jour",
            desc: "La promotion 'Pizza Party' est maintenant à -25%.",
            time: "Il y a 2h",
            isNew: true,
          ),
          _NotificationItem(
            icon: Icons.info_outline_rounded,
            title: "Bienvenue sur Investra",
            desc: "Commencez à explorer les meilleures offres autour de vous !",
            time: "Hier",
            isNew: false,
          ),
        ],
      ),
    );
  }
}

class _NotificationItem extends StatelessWidget {
  final IconData icon;
  final String title, desc, time;
  final bool isNew;

  const _NotificationItem({
    required this.icon,
    required this.title,
    required this.desc,
    required this.time,
    required this.isNew,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 15),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ClientDesign.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: Offset(0, 4),
          )
        ],
        border: isNew ? Border.all(color: ClientDesign.primaryLight, width: 1.5) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isNew ? ClientDesign.primaryLight : ClientDesign.primaryFaint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: ClientDesign.primary, size: 20),
          ),
          SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: ClientDesign.textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (isNew)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: ClientDesign.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 5),
                Text(
                  desc,
                  style: TextStyle(color: ClientDesign.textMuted, fontSize: 13, height: 1.4),
                ),
                SizedBox(height: 8),
                Text(
                  time,
                  style: TextStyle(color: ClientDesign.textMuted.withOpacity(0.6), fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
