import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([
    Firebase.initializeApp(),
    SharedPreferences.getInstance(),
  ]);
  final prefs = results[1] as SharedPreferences;
  runApp(ClubConnectApp(prefs: prefs));
}
