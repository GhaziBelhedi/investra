import 'package:flutter/material.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  PageController controller = PageController();
  int index = 0;

  final data = [
    {
      "title": "Économisez à chaque sortie",
      "desc":
          "Utilisez vos codes promo directement depuis l'application et naviguez vers le commerce en un clic.",
      "icon": Icons.monetization_on
    },
    {
      "title": "IA qui apprend vos préférences",
      "desc":
          "Notre intelligence artificielle analyse vos habitudes pour vous suggérer les offres les plus pertinentes.",
      "icon": Icons.auto_awesome
    },
    {
      "title": "Promos proches",
      "desc":
          "Découvrez les meilleures offres autour de vous en temps réel.",
      "icon": Icons.location_on
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Color(0xFFFFF9F5)], // Warm cream
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: controller,
                  onPageChanged: (i) => setState(() => index = i),
                  itemCount: data.length,
                  itemBuilder: (_, i) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // ICON CIRCLE (Glow effect)
                          Container(
                            padding: EdgeInsets.all(30),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withOpacity(0.04), // Soft shadow for light mode
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFF059669).withOpacity(0.15),
                                  blurRadius: 30,
                                  spreadRadius: 2,
                                )
                              ],
                            ),
                            child: Icon(
                              data[i]["icon"] as IconData,
                              size: 50,
                              color: Color(0xFFFF6B6B), // Vibrant Coral
                            ),
                          ),

                          SizedBox(height: 40),

                          // TITLE
                          Text(
                            data[i]["title"] as String,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF2D3436), // Soft Charcoal
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          SizedBox(height: 15),

                          // DESC
                          Text(
                            data[i]["desc"] as String,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF636E72), // Medium Charcoal
                              fontSize: 15,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // DOTS
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(data.length, (i) {
                  return AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: 4),
                    width: index == i ? 25 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: index == i
                          ? Color(0xFFFF6B6B) // Vibrant Coral
                          : Color(0xFFFFD1D1), // Soft Pink
                      borderRadius: BorderRadius.circular(20),
                    ),
                  );
                }),
              ),

              SizedBox(height: 30),

              // BUTTON
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: GestureDetector(
                  onTap: () {
                    if (index == data.length - 1) {
                      Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => LoginScreen()));
                    } else {
                      controller.nextPage(
                          duration: Duration(milliseconds: 300),
                          curve: Curves.easeInOut);
                    }
                  },
                  child: Container(
                    height: 55,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFFF6B6B), Color(0xFFFF8E53)], // Warm Sunset gradient
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0xFFFF6B6B).withOpacity(0.4),
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        )
                      ],
                    ),
                    child: Center(
                      child: Text(
                        "Continuer →",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: 15),

              // SKIP
              TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => LoginScreen()));
                },
                child: Text(
                  "Passer",
                  style: TextStyle(
                    color: Color(0xFF64748B), // Slate 500
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}