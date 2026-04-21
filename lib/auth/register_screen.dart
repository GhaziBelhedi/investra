import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {

  bool isClient = true;
  LatLng? selectedLocation;
  bool isLoading = false;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final commerceController = TextEditingController();
  final matriculeController = TextEditingController();

  String? selectedCategory;
  int focusedIndex = -1;
  bool obscure = true;
  final primary = Color(0xFFFF6B6B); // Vibrant Coral

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [

          /// BACKGROUND
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFFFF9F5), // Warm cream
                ],
              ),
            ),
          ),

          Positioned(top: -120, left: -100, child: glow(400)),
          Positioned(bottom: -150, right: -120, child: glow(500)),

          /// CARD
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(
                  width: 380,
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: ListView(
                    shrinkWrap: true,
                    children: [

                      Text("Créer un compte",
                          style: TextStyle(
                              color: Color(0xFF2D3436), // Soft Charcoal
                              fontSize: 26,
                              fontWeight: FontWeight.w800)),

                      SizedBox(height: 6),

                      Text("Rejoignez Investra",
                          style: TextStyle(color: Color(0xFF636E72))),

                      SizedBox(height: 25),

                      Row(
                        children: [
                          toggleBtn("Client", true),
                          SizedBox(width: 10),
                          toggleBtn("Entreprise", false),
                        ],
                      ),

                      SizedBox(height: 25),

                      field(0, nameController, "Nom complet",
                          Icons.person_outline),
                      SizedBox(height: 15),

                      field(1, emailController, "Email",
                          Icons.mail_outline),
                      SizedBox(height: 15),

                      field(2, passwordController, "Mot de passe",
                          Icons.lock_outline,
                          isPassword: true),

                      if (!isClient) ...[
                        SizedBox(height: 15),

                        field(3, commerceController,
                            "Nom du commerce",
                            Icons.store),

                        SizedBox(height: 15),

                        field(4, matriculeController,
                            "Matricule fiscal",
                            Icons.badge),

                        SizedBox(height: 20),

                        Text("Catégorie",
                            style: TextStyle(
                                color: Color(0xFF2D3436),
                                fontWeight: FontWeight.bold)),

                        SizedBox(height: 10),

                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('categories')
                              .orderBy('order')
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return CircularProgressIndicator(color: primary);
                            }
                            final docs = snapshot.data!.docs;
                            if (docs.isEmpty) {
                              return Text('Aucune catégorie disponible', style: TextStyle(color: Color(0xFF636E72)));
                            }
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: docs.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final cat = data['label'] as String? ?? '';
                                final colorHex = data['color'] as String? ?? '#6366F1';
                                final color = Color(int.parse(colorHex.replaceAll('#', '0xFF')));
                                bool selected = selectedCategory == cat;

                                return GestureDetector(
                                  onTap: () {
                                    setState(() => selectedCategory = cat);
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? color
                                          : color.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: selected ? color : color.withOpacity(0.3)
                                      )
                                    ),
                                    child: Text(
                                      cat,
                                      style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : color, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          }
                        ),

                        SizedBox(height: 20),

                        GestureDetector(
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => MapPickerScreen()),
                            );

                            if (result != null) {
                              setState(() => selectedLocation = result);
                            }
                          },
                            child: Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Color(0xFFFFF9F5), // Warm cream
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                selectedLocation == null
                                    ? "Choisir localisation"
                                    : "Lat: ${selectedLocation!.latitude.toStringAsFixed(4)}, "
                                      "Lng: ${selectedLocation!.longitude.toStringAsFixed(4)}",
                                style: TextStyle(color: Color(0xFF636E72)),
                              ),
                            ),
                        ),
                      ],

                      SizedBox(height: 30),

                      GestureDetector(
                        onTap: isLoading ? null : registerUser,
                        child: Container(
                          height: 55,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFFFF6B6B), // Coral
                                Color(0xFFFF8E53)
                              ],
                            ),
                          ),
                          child: Center(
                            child: Text(
                              isLoading
                                  ? "Chargement..."
                                  : "Créer mon compte",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: 20),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Déjà inscrit ? ",
                              style: TextStyle(color: Color(0xFF636E72))),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Text("Se connecter",
                                style: TextStyle(
                                    color: Color(0xFFFF6B6B), // Coral
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// REGISTER
  Future<void> registerUser() async {
    setState(() => isLoading = true);

    try {
      final userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final uid = userCredential.user!.uid;

      Map<String, dynamic> userData = {
        "name": nameController.text.trim(),
        "email": emailController.text.trim(),
        "role": isClient ? "client" : "entreprise",
        "createdAt": FieldValue.serverTimestamp(),
      };

      if (!isClient) {
        userData['commerceName'] = commerceController.text.trim();
        userData['matricule'] = matriculeController.text.trim();
        userData['cat'] = selectedCategory;
        if (selectedLocation != null) {
          userData['lat'] = selectedLocation!.latitude;
          userData['lng'] = selectedLocation!.longitude;
        }
        userData['status'] = 'pending'; // Requires admin approval
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(userData);

      if (!mounted) return;
      if (isClient) {
        Navigator.pushNamedAndRemoveUntil(context, "/home", (route) => false);
      } else {
        Navigator.pushNamedAndRemoveUntil(context, "/waiting_approval", (route) => false);
      }

    } catch (e) {
      print(e);
    }

    if (!mounted) return;
    setState(() => isLoading = false);
  }

  /// FIELD
  Widget field(int index, TextEditingController controller,
      String hint, IconData icon,
      {bool isPassword = false}) {

    bool isFocused = focusedIndex == index;

    return Focus(
      onFocusChange: (value) {
        setState(() => focusedIndex = value ? index : -1);
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Color(0xFFFFF9F5), // Warm cream
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isFocused
                ? Color(0xFFFF6B6B) // Coral
                : Colors.transparent,
          ),
        ),
        child: TextField(
          controller: controller,
          obscureText: isPassword ? obscure : false,
          style: TextStyle(color: Color(0xFF2D3436)),
          decoration: InputDecoration(
            icon: Icon(icon, color: Color(0xFF636E72)),
            hintText: hint,
            hintStyle: TextStyle(color: Color(0xFF94A3B8)), // Slate 400
            border: InputBorder.none,
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Color(0xFF636E72),
                    ),
                    onPressed: () {
                      setState(() => obscure = !obscure);
                    },
                  )
                : null,
          ),
        ),
      ),
    );
  }

  /// TOGGLE
  Widget toggleBtn(String text, bool client) {
    bool selected = isClient == client;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => isClient = client),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? primary : Color(0xFFFFF9F5), // Warm cream
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(text,
                style: TextStyle(
                    color: selected ? Colors.white : Color(0xFF636E72), // Charcoal
                    fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  /// GLOW
  Widget glow(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Color(0xFFFF6B6B).withOpacity(0.6), // Coral Glow
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// 🗺️ MAP PICKER (FIXED)
////////////////////////////////////////////////////////

class MapPickerScreen extends StatefulWidget {
  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {

  LatLng position = LatLng(35.0382, 9.4849);

  @override
  void initState() {
    super.initState();
    getLocation();
  }

  void getLocation() async {
    LocationPermission permission =
        await Geolocator.requestPermission();

    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {

      final pos = await Geolocator.getCurrentPosition();

      if (!mounted) return;
      setState(() {
        position = LatLng(pos.latitude, pos.longitude);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Choisir position"),
        backgroundColor: Color(0xFFFF6B6B), // Coral
      ),

      body: Stack(
        children: [

          FlutterMap(
            options: MapOptions(
              initialCenter: position,
              initialZoom: 15,
              onPositionChanged: (pos, _) {
                if (pos.center != null) {
                  position = pos.center!;
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate:
                    "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                tileProvider: CancellableNetworkTileProvider(),
                userAgentPackageName: 'com.investra.app',
              ),
            ],
          ),

          Center(
            child: Icon(Icons.location_pin,
                color: Colors.red, size: 45),
          ),

          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFFF6B6B), // Coral
                minimumSize: Size(double.infinity, 50),
              ),
              onPressed: () {
                Navigator.pop(context, position);
              },
              child: Text("Confirmer"),
            ),
          )
        ],
      ),
    );
  }
}