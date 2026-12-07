import 'package:flutter/material.dart';
import '../theme/bms_design.dart';

class BmsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const BmsCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Container(
    padding: padding, margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22), border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? BmsDesign.darkBorder : BmsDesign.lightBorder)),
    child: child);
}
class BmsBadge extends StatelessWidget {
  final String text;
  final Color? color;
  const BmsBadge(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: (color ?? BmsDesign.primaryOf(context)).withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: TextStyle(color: color ?? BmsDesign.primaryOf(context), fontSize: 10, fontWeight: FontWeight.w800)));
}
Widget bmsAmountRow(String title, String amount, {Color? color}) => Padding(padding: const EdgeInsets.symmetric(vertical: 6),
  child: Row(children: [Expanded(child: Text(title)), const SizedBox(width: 10), Flexible(child: Text(amount,
    style: TextStyle(fontWeight: FontWeight.w800, color: color), textAlign: TextAlign.end))]));
