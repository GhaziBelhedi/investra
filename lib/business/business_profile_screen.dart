import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'business_navbar.dart';
import '../design/business/business_design.dart';

class BusinessProfileScreen extends StatelessWidget {
  final String businessId;

  const BusinessProfileScreen({super.key, required this.businessId});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: BusinessDesign.bg,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: BusinessDesign.textDark),
        title: const Text(
          "My Profile",
          style: TextStyle(
            color: BusinessDesign.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),

      body: SafeArea(
        child: FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(businessId)
              .get(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            var data = snapshot.data!.data() as Map<String, dynamic>?;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                children: [
                  /// 👤 AVATAR
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: BusinessDesign.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(color: BusinessDesign.primary.withOpacity(0.2), width: 2),
                    ),
                    child: const Center(
                      child: Icon(Icons.storefront_outlined, size: 48, color: BusinessDesign.primary),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// NAME
                  Text(
                    data?['commerceName'] ?? data?['name'] ?? "Entreprise",
                    style: const TextStyle(
                      color: BusinessDesign.textDark,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 6),

                  /// EMAIL
                  Text(
                    user?.email ?? "",
                    style: const TextStyle(
                      color: BusinessDesign.textMuted,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 40),

                  /// INFO
                  _infoTile(Icons.category_outlined, "Category", data?['cat']),
                  _infoTile(Icons.phone_outlined, "Phone", data?['phone']),
                  _infoTile(Icons.location_city_outlined, "City", data?['city']),

                  const Spacer(),

                  /// 🚪 LOGOUT
                  GestureDetector(
                    onTap: () async {
                      await FirebaseAuth.instance.signOut();

                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        "/login",
                        (route) => false,
                      );
                    },
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.red[600]!, Colors.redAccent],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.redAccent.withOpacity(0.3),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            "Logout",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),

    );
  }

  Widget _infoTile(IconData icon, String title, dynamic value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: BusinessDesign.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BusinessDesign.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: BusinessDesign.textMuted.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: BusinessDesign.primary.withOpacity(0.8), size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: BusinessDesign.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value?.toString() ?? "-",
            style: const TextStyle(
              color: BusinessDesign.textDark,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
