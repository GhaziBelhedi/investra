import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../design/client/client_design.dart';

class ProfileScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: ClientDesign.primaryFaint,
      appBar: AppBar(
        title: Text(
          "Mon Profil",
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            /// AVATAR CARD
            Container(
              padding: EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: ClientDesign.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 15,
                    offset: Offset(0, 8),
                  )
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: ClientDesign.primaryLight,
                        child: Icon(Icons.person, size: 50, color: ClientDesign.primary),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: ClientDesign.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Icon(Icons.edit, size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20),
                  Text(
                    user?.displayName ?? "Utilisateur Investra",
                    style: TextStyle(
                      color: ClientDesign.textDark,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    user?.email ?? "No Email",
                    style: TextStyle(color: ClientDesign.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),

            SizedBox(height: 30),

            /// MENU ITEMS
            _ProfileMenuItem(icon: Icons.person_outline, title: "Informations personnelles"),
            _ProfileMenuItem(icon: Icons.favorite_outline, title: "Mes favoris"),
            _ProfileMenuItem(icon: Icons.history, title: "Historique des offres"),
            _ProfileMenuItem(icon: Icons.settings_outlined, title: "Paramètres"),
            _ProfileMenuItem(icon: Icons.help_outline, title: "Aide & Support"),

            SizedBox(height: 30),

            /// LOGOUT
            GestureDetector(
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.pushReplacementNamed(context, "/login");
              },
              child: Container(
                height: 55,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Text(
                    "Se déconnecter",
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;

  const _ProfileMenuItem({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: ClientDesign.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ClientDesign.border.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: ClientDesign.primary, size: 22),
          SizedBox(width: 15),
          Text(
            title,
            style: TextStyle(
              color: ClientDesign.textDark,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          Spacer(),
          Icon(Icons.arrow_forward_ios, color: ClientDesign.textMuted.withOpacity(0.3), size: 14),
        ],
      ),
    );
  }
}
