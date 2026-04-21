import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'business_navbar.dart';
import '../design/business/business_design.dart';

class ManagePromosScreen extends StatefulWidget {
  final String businessId;

  const ManagePromosScreen({super.key, required this.businessId});

  @override
  State<ManagePromosScreen> createState() => _ManagePromosScreenState();
}

class _ManagePromosScreenState extends State<ManagePromosScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BusinessDesign.bg,

      /// 🔥 APPBAR
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: BusinessDesign.textDark),
        title: const Text(
          "Manage Promotions",
          style: TextStyle(
            color: BusinessDesign.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),

      /// 🔥 BODY
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('promos')
              .where('businessId', isEqualTo: widget.businessId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.data!.docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.campaign_outlined,
                      size: 80,
                      color: BusinessDesign.textMuted.withOpacity(0.3),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "No promotions found.",
                      style: TextStyle(color: BusinessDesign.textMuted, fontSize: 16),
                    ),
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              children: snapshot.data!.docs.map((doc) {
                var data = doc.data() as Map<String, dynamic>;
                return _promoCard(context, doc.id, data);
              }).toList(),
            );
          },
        ),
      ),

    );
  }

  /// 🔥 PREMIUM PROMO CARD
  Widget _promoCard(BuildContext context, String id, Map<String, dynamic> data) {
    String title = data['title'] ?? "";
    int discount = data['discount'] ?? 0;
    String status = data['status'] ?? "active";
    int views = data['views'] ?? 0;
    int used = data['used'] ?? 0;

    bool isActive = status == "approved" || status == "active";
    Color statusColor = isActive ? BusinessDesign.success : BusinessDesign.textMuted;
    String statusText = isActive ? "Active" : "Inactive";

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BusinessDesign.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BusinessDesign.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: BusinessDesign.textMuted.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: BusinessDesign.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.local_offer_rounded, color: BusinessDesign.primary, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: BusinessDesign.textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "-$discount% OFF",
                      style: const TextStyle(
                        color: BusinessDesign.success,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "$views views • $used redemptions",
                      style: const TextStyle(color: BusinessDesign.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          const Divider(color: BusinessDesign.border),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              /// STATUS BADGE
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(radius: 3, backgroundColor: statusColor),
                    const SizedBox(width: 6),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              /// ACTIONS
              Row(
                children: [
                  /// ▶️ START
                  IconButton(
                    icon: Icon(Icons.play_circle_fill, color: BusinessDesign.success.withOpacity(isActive ? 0.3 : 1)),
                    tooltip: "Activate",
                    onPressed: isActive ? null : () {
                      FirebaseFirestore.instance
                          .collection('promos')
                          .doc(id)
                          .update({"status": "active"});
                    },
                  ),

                  /// ⛔ PAUSE
                  IconButton(
                    icon: Icon(Icons.pause_circle_filled, color: BusinessDesign.textMuted.withOpacity(!isActive ? 0.3 : 1)),
                    tooltip: "Pause",
                    onPressed: !isActive ? null : () {
                      FirebaseFirestore.instance
                          .collection('promos')
                          .doc(id)
                          .update({"status": "ended"});
                    },
                  ),

                  /// 🗑 DELETE
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    tooltip: "Delete",
                    onPressed: () {
                      FirebaseFirestore.instance
                          .collection('promos')
                          .doc(id)
                          .delete();

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Promotion deleted permanently."),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
