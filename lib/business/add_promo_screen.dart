import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';
import '../design/business/business_design.dart';

class AddPromoScreen extends StatefulWidget {
  const AddPromoScreen({super.key});

  @override
  State<AddPromoScreen> createState() => _AddPromoScreenState();
}

class _AddPromoScreenState extends State<AddPromoScreen> {
  final titleController = TextEditingController();
  final descController = TextEditingController();
  final discountController = TextEditingController();
  final codeController = TextEditingController();
  final conditionsController = TextEditingController();

  DateTime? selectedDate;
  bool isLoading = false;

  /// 🔥 ADD PROMO FUNCTION
  Future<void> addPromo() async {
    setState(() => isLoading = true);

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      if (titleController.text.isEmpty ||
          descController.text.isEmpty ||
          discountController.text.isEmpty) {
        throw Exception("Required fields cannot be empty");
      }

      final businessDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!businessDoc.exists) {
        throw Exception("Business not found");
      }

      final data = businessDoc.data();

      await FirebaseFirestore.instance.collection('promos').add({
        "title": titleController.text.trim(),
        "description": descController.text.trim(),
        "discount": int.tryParse(discountController.text.trim()) ?? 0,
        "code": codeController.text.trim(),
        "conditions": conditionsController.text.trim(),
        "expirationDate": selectedDate,
        "businessId": uid,
        "businessName": data?['commerceName'] ?? data?['name'] ?? "",
        "category": data?['cat'],
        "lat": data?['lat'],
        "lng": data?['lng'],
        "status": "approved",
        "views": 0,
        "clicks": 0,
        "used": 0,
        "createdAt": FieldValue.serverTimestamp(),
      });

      await NotificationService.sendNotificationToUsers(
        "🔥 New Promotion!",
        "Discover the latest offer now.",
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: BusinessDesign.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "🎉 Promotion created successfully!",
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text(e.toString(), style: const TextStyle(color: Colors.white)),
        ),
      );
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BusinessDesign.bg,

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: BusinessDesign.textDark),
        title: const Text(
          "New Promotion", 
          style: TextStyle(color: BusinessDesign.textDark, fontWeight: FontWeight.bold)
        ),
        centerTitle: true,
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              /// TITLE
              label("OFFER TITLE"),
              input("E.g: Mega Weekend Sale -40%", titleController),
              const SizedBox(height: 20),

              /// DESCRIPTION
              label("DESCRIPTION"),
              input("Describe the value of your promotion...", descController, maxLines: 3),
              const SizedBox(height: 20),

              /// REDUCTION + CODE
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        label("DISCOUNT (%)"),
                        input(
                          "E.g: 40",
                          discountController,
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        label("PROMO CODE"),
                        input(
                          "SUMMER40",
                          codeController,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              /// DATE
              label("EXPIRATION DATE"),
              datePicker(),
              const SizedBox(height: 20),

              /// IMAGES
              label("MEDIA (OPTIONAL)"),
              imageBox(),
              const SizedBox(height: 20),

              /// CONDITIONS
              label("TERMS & CONDITIONS"),
              input(
                "Specify any restrictions or requirements...",
                conditionsController,
                maxLines: 3,
              ),

              const SizedBox(height: 40),

              /// SUBMIT
              GestureDetector(
                onTap: isLoading ? null : addPromo,
                child: Container(
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [BusinessDesign.primary, BusinessDesign.primaryLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: BusinessDesign.primary.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Center(
                    child: isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                          )
                        : const Text(
                            "Publish Promotion",
                            style: TextStyle(
                              color: Colors.white, 
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  /// UI WIDGETS

  Widget label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text, 
        style: const TextStyle(
          color: BusinessDesign.textMuted, 
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        )
      ),
    );
  }

  Widget input(
    String hint,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(color: BusinessDesign.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: BusinessDesign.textMuted.withOpacity(0.5)),
        filled: true,
        fillColor: BusinessDesign.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), 
          borderSide: BorderSide(color: BusinessDesign.border.withOpacity(0.5))
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), 
          borderSide: const BorderSide(color: BusinessDesign.primary, width: 2)
        ),
      ),
    );
  }

  Widget datePicker() {
    return GestureDetector(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime(2030),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: BusinessDesign.primary,
                  onPrimary: Colors.white,
                  onSurface: BusinessDesign.textDark,
                ),
              ),
              child: child!,
            );
          },
        );

        if (date != null) {
          setState(() => selectedDate = date);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: BusinessDesign.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: BusinessDesign.border.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              selectedDate == null
                  ? "Select a date"
                  : DateFormat('MMM dd, yyyy').format(selectedDate!),
              style: TextStyle(
                color: selectedDate == null ? BusinessDesign.textMuted.withOpacity(0.5) : BusinessDesign.textDark,
                fontSize: 15,
              ),
            ),
            Icon(Icons.calendar_month_outlined, color: BusinessDesign.textMuted.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }

  Widget imageBox() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: BusinessDesign.surface,
        border: Border.all(color: BusinessDesign.border.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined, color: BusinessDesign.textMuted.withOpacity(0.5), size: 32),
            const SizedBox(height: 8),
            const Text(
              "Upload Photos",
              style: TextStyle(color: BusinessDesign.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
