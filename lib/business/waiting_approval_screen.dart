import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'business_main_screen.dart';
import '../design/business/business_design.dart';

class WaitingApprovalScreen extends StatelessWidget {
  const WaitingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: Colors.white,

      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .snapshots(),

        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!;
          final status = data['status'] ?? 'pending';

          // 🚀 AUTO-REDIRECT TO DASHBOARD
          if (status == "active") {
            Future.microtask(() {
              if (Navigator.canPop(context)) {
                Navigator.pushReplacementNamed(context, "/business_dashboard");
              } else {
                Navigator.pushNamedAndRemoveUntil(context, "/business_dashboard", (route) => false);
              }
            });
          }

          final isRejected = status == "rejected" || status == "refused";

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isRejected 
                          ? Colors.red.withOpacity(0.1) 
                          : BusinessDesign.success.withOpacity(0.1),
                    ),
                    child: Icon(
                      isRejected ? Icons.cancel_outlined : Icons.hourglass_top_rounded,
                      color: isRejected ? Colors.red : BusinessDesign.success,
                      size: 64,
                    ),
                  ),

                  const SizedBox(height: 32),

                  Text(
                    isRejected ? "Demande Refusée" : "Inscription Reçue 🙏",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: BusinessDesign.textDark,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    isRejected 
                        ? "Désolé, votre demande d'ouverture de compte entreprise a été refusée par l'administrateur."
                        : "Votre compte est actuellement en attente de validation. Cette étape prend généralement moins de 24h.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: BusinessDesign.textMuted,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 48),

                  if (!isRejected)
                    Column(
                      children: [
                        const CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(BusinessDesign.success),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "Vérification en cours...",
                          style: TextStyle(
                            color: BusinessDesign.success,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: BusinessDesign.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(
                        "Se déconnecter",
                        style: TextStyle(color: BusinessDesign.textDark, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}