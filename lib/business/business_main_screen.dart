import 'package:flutter/material.dart';
import '../design/business/business_design.dart';

// Import the individual views
import 'dashboard_screen.dart';
import 'add_promo_screen.dart';
import 'manage_promos_screen.dart';
import 'business_profile_screen.dart';

// Import the newly refactored Navbar
import 'business_navbar.dart';

class BusinessMainScreen extends StatefulWidget {
  final String businessId;

  const BusinessMainScreen({super.key, required this.businessId});

  @override
  State<BusinessMainScreen> createState() => _BusinessMainScreenState();
}

class _BusinessMainScreenState extends State<BusinessMainScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    // Initialize the screens exactly once
    _screens = [
      DashboardScreen(businessId: widget.businessId),
      const AddPromoScreen(),
      ManagePromosScreen(businessId: widget.businessId),
      BusinessProfileScreen(businessId: widget.businessId),
    ];
  }

  void _onTabChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BusinessDesign.bg,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BusinessNavbar(
        currentIndex: _currentIndex,
        businessId: widget.businessId,
        onTabChanged: _onTabChanged,
      ),
    );
  }
}
