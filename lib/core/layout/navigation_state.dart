import 'package:flutter/material.dart';
final bmsNavigationIndex = ValueNotifier<int>(0);
const bmsNavigationItems = [
  BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'الرئيسية'),
  BottomNavigationBarItem(icon: Icon(Icons.folder_outlined), label: 'المشاريع'),
  BottomNavigationBarItem(icon: Icon(Icons.request_quote_outlined), label: 'عروض الأسعار'),
  BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'الفواتير'),
  BottomNavigationBarItem(icon: Icon(Icons.more_horiz), label: 'المزيد'),
];
