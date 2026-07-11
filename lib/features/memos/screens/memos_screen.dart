import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/memos_provider.dart';
import 'create_memo_screen.dart';

class MemosScreen extends StatefulWidget {
  const MemosScreen({super.key});

  @override
  State<MemosScreen> createState() => _MemosScreenState();
}

class _MemosScreenState extends State<MemosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<MemosProvider>(context, listen: false).fetchMemos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المذكرات العامة'),
        centerTitle: true,
      ),
      body: Consumer<MemosProvider>(
        builder: (context, memosProv, child) {
          if (memosProv.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (memosProv.error != null) {
            return Center(child: Text('خطأ: ${memosProv.error}'));
          }

          if (memosProv.memos.isEmpty) {
            return const Center(child: Text('لا توجد مذكرات محفوظة'));
          }

          return ListView.builder(
            itemCount: memosProv.memos.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final memo = memosProv.memos[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Text(
                    memo.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (memo.toName != null && memo.toName!.isNotEmpty)
                          Text('إلى: ${memo.toName}', style: const TextStyle(color: Colors.grey)),
                        if (memo.date != null && memo.date!.isNotEmpty)
                          Text('التاريخ: ${memo.date}', style: const TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('حذف المذكرة'),
                          content: const Text('هل أنت متأكد من رغبتك في حذف هذه المذكرة؟'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                              onPressed: () {
                                memosProv.deleteMemo(memo.id);
                                Navigator.pop(ctx);
                              },
                              child: const Text('حذف'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CreateMemoScreen(memo: memo),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateMemoScreen()),
          );
        },
        tooltip: 'إضافة مذكرة جديدة',
        child: const Icon(Icons.add),
      ),
    );
  }
}
