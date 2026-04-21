import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../design/business/business_design.dart';

class BusinessNavbar extends StatelessWidget {
  final int currentIndex;
  final String businessId;
  final Function(int) onTabChanged;

  const BusinessNavbar({
    super.key,
    required this.currentIndex,
    required this.businessId,
    required this.onTabChanged,
  });

  final List<IconData> icons = const [
    Icons.grid_view_rounded,
    Icons.add_circle_rounded,
    Icons.tune_rounded,
    Icons.person_rounded,
  ];

  final List<String> labels = const ["Overview", "New", "Manage", "Profile"];

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          color: BusinessDesign.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: BusinessDesign.primary.withOpacity(0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Stack(
          children: [
            /// ACTIVE INDICATOR
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              left: ((width - 40) / 4) * currentIndex + (((width - 40) / 4) - 50) / 2,
              top: 10,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: BusinessDesign.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),

            /// ITEMS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(icons.length, (index) {
                bool active = currentIndex == index;

                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => onTabChanged(index),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icons[index],
                              color: active ? BusinessDesign.primary : BusinessDesign.textMuted.withOpacity(0.5),
                              size: 24,
                            ),
                            const SizedBox(height: 4),
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 200),
                              opacity: active ? 1 : 0,
                              child: Text(
                                labels[index],
                                style: const TextStyle(
                                  color: BusinessDesign.primary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),

                        /// BADGE (manage only)
                        if (index == 2)
                          Positioned(
                            top: 14,
                            right: 28,
                            child: StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('promos')
                                  .where('businessId', isEqualTo: businessId)
                                  .snapshots(),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) return const SizedBox();

                                int count = snapshot.data!.docs.length;
                                if (count == 0) return const SizedBox();

                                return Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: BusinessDesign.success,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    count.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
