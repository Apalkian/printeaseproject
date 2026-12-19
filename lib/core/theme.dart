import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const kPrimary = Color(0xFF1E5AA8);
const kGreen = Color(0xFF2E7D32);
const kOrange = Color(0xFFE67E22);
const kRed = Color(0xFFC62828);

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kPrimary, primary: kPrimary),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: kPrimary,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: kPrimary, fontSize: 20, fontWeight: FontWeight.bold),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );
}

final _peso = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
String peso(num v) => _peso.format(v);
String formatDate(DateTime d) => DateFormat('MMM d, y • h:mm a').format(d);
