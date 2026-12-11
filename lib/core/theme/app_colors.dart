import 'package:flutter/material.dart';

class AppColor {
  // Primary Colors - WhatsApp-inspired palette
  static const Color primary = Color(0xFF075E54); // Deep Teal
  static const Color primaryLight = Color(0xFF128C7E); // Teal
  static const Color accent = Color(0xFF25D366); // WhatsApp Green

  // Backgrounds
  static const Color backgroundLight = Color(0xFFF0F2F5); // Light Grey
  static const Color backgroundDark = Color(0xFF0B141A); // Dark Blue-Grey
  static const Color chatBgLight = Color(0xFFECE5DD); // Warm Beige
  static const Color chatBgDark = Color(0xFF0D1418); // Very Dark
  static const Color chatBackground = Color(0xFFFFFFFF); // White for clean chat background
  static const Color background = Color(0xFFF0F2F5); // Default background

  // Message Bubbles
  static const Color sentMessageLight = Color(0xFFDCF8C6); // Light Green
  static const Color sentMessageDark = Color(0xFF056162); // Dark Teal
  static const Color receivedMessageLight = Color(0xFFFFFFFF); // White
  static const Color receivedMessageDark = Color(0xFF1F2C33); // Dark Grey
  static const Color sentMessage = Color(0xFFDCF8C6); // Default sent
  static const Color receivedMessage = Color(0xFFFFFFFF); // Default received

  // Status Colors
  static const Color online = Color(0xFF25D366);
  static const Color typing = Color(0xFF00A884);
  static const Color unread = Color(0xFF25D366);

  // Semantic Colors
  static const Color error = Color(0xFFDC3545);
  static const Color warning = Color(0xFFFFC107);
  static const Color success = Color(0xFF28A745);
  static const Color info = Color(0xFF17A2B8);

  // Text
  static const Color textPrimary = Color(0xFF212121); // Dark Grey/Near Black
  static const Color textSecondary = Color(0xFF757575); // Medium Grey

  // General
  static Color whiteOrNot(Brightness brightness) {
    return brightness == Brightness.dark ? Colors.white : Colors.black;
  }

  static Color blackOrNot(Brightness brightness) {
    return brightness != Brightness.dark ? Colors.white : Colors.black;
  }

  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color grey = Colors.grey;
  static const Color transparent = Colors.transparent;
}
