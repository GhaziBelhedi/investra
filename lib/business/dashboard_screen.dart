import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../design/business/business_design.dart';
import 'add_promo_screen.dart';
import '../client/live_stream_screen.dart';

class DashboardScreen extends StatelessWidget {
  final String businessId;

  const DashboardScreen({super.key, required this.businessId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BusinessDesign.bg,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(businessId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: BusinessDesign.primary));
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(
                child: Text("No Data", style: TextStyle(color: BusinessDesign.textDark)),
              );
            }

            final doc = snapshot.data!;
            final data = doc.data() as Map<String, dynamic>? ?? {};
            final stats = data['stats'] as Map<String, dynamic>? ?? {};

            String businessName = data['commerceName'] ?? data['name'] ?? "My Business";

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      /// ── HEADER ───────────────────────────────────────────────
                      _buildHeader(businessName),
                      const SizedBox(height: 32),

                      /// ── QUICK ACTIONS ────────────────────────────────────────
                      _buildQuickActions(context, businessName),
                      const SizedBox(height: 36),

                      /// ── STATS OVERVIEW ───────────────────────────────────────
                      const Text(
                        "Overview",
                        style: TextStyle(
                          color: BusinessDesign.textDark,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildStatsRow(stats),
                      const SizedBox(height: 36),

                      /// ── ANALYTICS CHART ──────────────────────────────────────
                      const Text(
                        "Sales Analytics",
                        style: TextStyle(
                          color: BusinessDesign.textDark,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const _AnalyticsChart(),
                      const SizedBox(height: 40),

                      /// ── RECENT ACTIVITY ──────────────────────────────────────
                      const Text(
                        "Recent Activity",
                        style: TextStyle(
                          color: BusinessDesign.textDark,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildRecentActivity(),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// ==============================
  /// WIDGET BUILDERS
  /// ==============================

  Widget _buildHeader(String name) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Welcome back,",
              style: TextStyle(
                color: BusinessDesign.textMuted.withOpacity(0.8),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              name,
              style: const TextStyle(
                color: BusinessDesign.textDark,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: BusinessDesign.surface,
            shape: BoxShape.circle,
            border: Border.all(color: BusinessDesign.border),
            boxShadow: [
              BoxShadow(
                color: BusinessDesign.textMuted.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : "B",
              style: const TextStyle(
                color: BusinessDesign.primary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context, String businessName) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ActionPill(
          icon: Icons.add,
          label: "New Promo",
          color: BusinessDesign.primary,
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPromoScreen()));
          },
        ),
        _ActionPill(
          icon: Icons.podcasts,
          label: "Go Live",
          color: Colors.redAccent,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LiveStreamScreen(
                  channelName: "live_$businessId",
                  isBroadcaster: true,
                  merchantName: businessName,
                ),
              ),
            );
          },
        ),
        _ActionPill(
          icon: Icons.receipt_long,
          label: "Reports",
          color: BusinessDesign.success,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Downloading quarterly report...")),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatsRow(Map<String, dynamic> stats) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _StatCard(
            title: "Total Revenue",
            value: "\$12,450.00",
            trend: "+8.1%",
            isPositive: true,
            icon: Icons.attach_money_rounded,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: "Active Promos",
            value: (stats['active_promos'] ?? 3).toString(),
            trend: "Stable",
            isPositive: true,
            icon: Icons.local_offer_outlined,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: "Total Views",
            value: (stats['views'] ?? "4.2K").toString(),
            trend: "+12.5%",
            isPositive: true,
            icon: Icons.remove_red_eye_outlined,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: "Followers",
            value: "1,240",
            trend: "-1.2%",
            isPositive: false,
            icon: Icons.people_outline,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Column(
      children: [
        _ActivityTile(
          title: "Order #4092",
          subtitle: "2x Standard Pizza - Code SUMMER20",
          amount: "+\$24.50",
          time: "Just now",
          icon: Icons.shopping_bag_outlined,
        ),
        _ActivityTile(
          title: "New Follower",
          subtitle: "Sarah Jenkins started following you",
          amount: "",
          time: "2 hours ago",
          icon: Icons.person_add_alt_1_outlined,
          isAlert: true,
        ),
        _ActivityTile(
          title: "Order #4091",
          subtitle: "1x Large Fries - Code WELCOME",
          amount: "+\$4.00",
          time: "5 hours ago",
          icon: Icons.shopping_bag_outlined,
        ),
      ],
    );
  }
}

/// ==============================
/// LOCAL WIDGETS
/// ==============================

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String trend;
  final bool isPositive;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.trend,
    required this.isPositive,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    Color trendColor = isPositive ? BusinessDesign.success : Colors.redAccent;

    return Container(
      width: 150,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: BusinessDesign.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: BusinessDesign.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: BusinessDesign.textMuted.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: BusinessDesign.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: BusinessDesign.primary, size: 20),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: BusinessDesign.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: BusinessDesign.textDark,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: trendColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPositive ? Icons.trending_up : Icons.trending_down,
                  color: trendColor,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  trend,
                  style: TextStyle(
                    color: trendColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String amount;
  final String time;
  final IconData icon;
  final bool isAlert;

  const _ActivityTile({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.time,
    required this.icon,
    this.isAlert = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BusinessDesign.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BusinessDesign.border.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (isAlert ? BusinessDesign.primary : BusinessDesign.success).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isAlert ? BusinessDesign.primary : BusinessDesign.success,
              size: 20,
            ),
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
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: BusinessDesign.textMuted,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (amount.isNotEmpty) ...[
            const SizedBox(width: 10),
            Text(
              amount,
              style: const TextStyle(
                color: BusinessDesign.success,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// ==============================
/// ADVANCED CHART
/// ==============================

class _AnalyticsChart extends StatelessWidget {
  const _AnalyticsChart();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      decoration: BoxDecoration(
        color: BusinessDesign.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: BusinessDesign.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: BusinessDesign.textMuted.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _AdvancedBezierPainter(),
        child: Container(),
      ),
    );
  }
}

class _AdvancedBezierPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Grid Lines & Y-Axis Labels
    final gridPaint = Paint()
      ..color = BusinessDesign.border.withOpacity(0.8)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final textStyle = TextStyle(
      color: BusinessDesign.textMuted.withOpacity(0.8),
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    List<String> yLabels = ["0", "5k", "10k", "15k"];
    double usableHeight = size.height - 20;

    for (int i = 0; i < yLabels.length; i++) {
      double y = usableHeight - (i * (usableHeight / (yLabels.length - 1)));

      // Draw Dashed or Solid Grid Line
      canvas.drawLine(Offset(30, y), Offset(size.width, y), gridPaint);

      // Draw Text
      textPainter.text = TextSpan(text: yLabels[i], style: textStyle);
      textPainter.layout();
      textPainter.paint(canvas, Offset(0, y - 6));
    }

    // 2. Data Points
    final List<Offset> normalizedPoints = [
      Offset(40, size.height - 20),
      Offset(size.width * 0.25, size.height * 0.6),
      Offset(size.width * 0.4, size.height * 0.8),
      Offset(size.width * 0.6, size.height * 0.4),
      Offset(size.width * 0.8, size.height * 0.5),
      Offset(size.width, size.height * 0.2),
    ];

    // 3. Draw Path
    final path = Path();
    path.moveTo(normalizedPoints[0].dx, normalizedPoints[0].dy);

    for (int i = 1; i < normalizedPoints.length; i++) {
      final p0 = normalizedPoints[i - 1];
      final p1 = normalizedPoints[i];
      final controlPoint1 = Offset(p0.dx + (p1.dx - p0.dx) / 2, p0.dy);
      final controlPoint2 = Offset(p0.dx + (p1.dx - p0.dx) / 2, p1.dy);

      path.cubicTo(
        controlPoint1.dx, controlPoint1.dy,
        controlPoint2.dx, controlPoint2.dy,
        p1.dx, p1.dy,
      );
    }

    // 4. Draw Gradient Fill
    final fillPath = Path.from(path);
    fillPath.lineTo(size.width, size.height - 20);
    fillPath.lineTo(40, size.height - 20);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          BusinessDesign.primary.withOpacity(0.5),
          BusinessDesign.primary.withOpacity(0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    // 5. Draw Stroke
    final strokePaint = Paint()
      ..color = BusinessDesign.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, strokePaint);

    // 6. Draw End Data Point Dot
    final pointPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final outerPointPaint = Paint()
      ..color = BusinessDesign.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(normalizedPoints.last, 4, pointPaint);
    canvas.drawCircle(normalizedPoints.last, 4, outerPointPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
