import 'package:flutter/material.dart';

const projectWorkspaceTabs = [
  'نظرة عامة', 'تقدير التكلفة', 'عروض الأسعار', 'الفواتير', 'المشتريات', 'المصروفات',
  'المخازن', 'المهام', 'العهد', 'المستندات', 'التقارير', 'الاجتماعات', 'الجدولة الزمنية',
];

Future<int?> showProjectTabPicker(BuildContext context) => showModalBottomSheet<int>(
  context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
  builder: (sheetContext) => SafeArea(top: false, minimum: const EdgeInsets.only(bottom: 16),
    child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .65,
      child: Column(children: [
        const Padding(padding: EdgeInsets.only(bottom: 12),
          child: Text('أقسام المشروع', style: TextStyle(fontWeight: FontWeight.w800))),
        Expanded(child: LayoutBuilder(builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
          return GridView.builder(
            key: const ValueKey('project-sections-grid'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: projectWorkspaceTabs.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: constraints.maxWidth < 360 || scale > 1.3 ? 2 : 3,
              mainAxisExtent: 56 + 24 * scale, crossAxisSpacing: 8, mainAxisSpacing: 8),
            itemBuilder: (_, index) => OutlinedButton(
              key: ValueKey('project-section-' + index.toString()),
              onPressed: () => Navigator.pop(sheetContext, index),
              child: Text(projectWorkspaceTabs[index], textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11))),
          );
        })),
      ]))),
);
