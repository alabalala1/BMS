import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'navigation_state.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/projects/screens/projects_screen.dart';
import '../../features/quotations/screens/quotations_screen.dart';
import '../../features/invoices/screens/invoices_screen.dart';
import '../../features/more/screens/more_screen.dart';
import '../../features/projects/screens/create_project_screen.dart';
import '../../features/quotations/screens/create_quotation_screen.dart';
import '../../features/invoices/screens/create_invoice_screen.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = bmsNavigationIndex.value;
  @override
  void initState() { super.initState(); bmsNavigationIndex.addListener(_navigate); }
  void _navigate() { if (mounted) setState(() => _currentIndex = bmsNavigationIndex.value); }
  @override
  void dispose() { bmsNavigationIndex.removeListener(_navigate); super.dispose(); }


  final List<Widget> _screens = [
    const DashboardScreen(), // الرئيسية
    const ProjectsScreen(), // المشاريع
    const QuotationsScreen(), // عروض الأسعار
    const InvoicesScreen(), // الفواتير
    const MoreScreen(), // المزيد
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        
        final bool shouldPop = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('تأكيد الخروج'),
            content: const Text('هل أنت متأكد أنك تريد الخروج من التطبيق؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                child: const Text('خروج'),
              ),
            ],
          ),
        ) ?? false;

        if (shouldPop && context.mounted) {
           SystemNavigator.pop(); // Actually pop the app
        }
      },
      child: Scaffold(
        body: _screens[_currentIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
              bmsNavigationIndex.value = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF0D9488),
          unselectedItemColor: Colors.grey,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: 'الرئيسية',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.folder),
              label: 'المشاريع',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.request_quote),
              label: 'عروض الأسعار',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt),
              label: 'الفواتير',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.more_horiz),
              label: 'المزيد',
            ),
          ],
        ),
        floatingActionButton: _buildFloatingActionButton(context),
      ),
    );
  }

  Widget? _buildFloatingActionButton(BuildContext context) {
    if (_currentIndex == 0) {
      // الرئيسية
      return FloatingActionButton(
        onPressed: () {
          _showMainActionSheet(context);
        },
        child: const Icon(Icons.add),
      );
    }
    return null;
  }

  void _showMainActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.folder_open, color: Colors.blue),
                title: const Text('مشروع جديد'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CreateProjectScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.request_quote, color: Colors.orange),
                title: const Text('عرض سعر'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CreateQuotationScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.payment, color: Colors.green),
                title: const Text('فاتورة جديدة'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CreateInvoiceScreen()),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}


