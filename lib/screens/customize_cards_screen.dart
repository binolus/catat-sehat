import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class CustomizeCardsScreen extends StatefulWidget {
  final List<CardSetting> initialSettings;

  const CustomizeCardsScreen({super.key, required this.initialSettings});

  @override
  State<CustomizeCardsScreen> createState() => _CustomizeCardsScreenState();
}

class _CustomizeCardsScreenState extends State<CustomizeCardsScreen> {
  late List<CardSetting> _items;

  @override
  void initState() {
    super.initState();
    _items = List<CardSetting>.from(widget.initialSettings);
  }

  IconData _iconFor(MetricCardType t) => switch (t) {
        MetricCardType.bmi => Icons.monitor_weight_outlined,
        MetricCardType.bloodPressure => Icons.favorite_outline_rounded,
        MetricCardType.bloodSugar => Icons.water_drop_outlined,
        MetricCardType.cholesterol => Icons.science_outlined,
        MetricCardType.uricAcid => Icons.biotech_outlined,
        MetricCardType.liver => Icons.medical_information_outlined,
        MetricCardType.kidney => Icons.health_and_safety_outlined,
        MetricCardType.hba1c => Icons.bloodtype_outlined,
        MetricCardType.spo2Temp => Icons.air_rounded,
        MetricCardType.sleep => Icons.bedtime_outlined,
        MetricCardType.waist => Icons.straighten_rounded,
      };

  Future<void> _save() async {
    await DatabaseHelper.instance.saveCardSettings(_items);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Scaffold(
      backgroundColor: cs.bgBottom,
      appBar: AppBar(
        title: const Text('Atur Status Kesehatan'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Text(
              'Aktifkan kartu yang ingin tampil di beranda dan tahan ikon garis untuk mengubah urutan.',
              style: TextStyle(fontSize: 13, color: cs.textSecondary),
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: _items.length,
              onReorderItem: (oldIndex, newIndex) {
                setState(() {
                  final item = _items.removeAt(oldIndex);
                  _items.insert(newIndex, item);
                });
              },
              itemBuilder: (ctx, i) {
                final item = _items[i];
                return Container(
                  key: ValueKey(item.type.key),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: cs.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cs.border, width: cs.borderWidth),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.primary.withValues(alpha: 0.14),
                      child: Icon(_iconFor(item.type),
                          color: cs.primary, size: 20),
                    ),
                    title: Text(
                      item.type.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: cs.textPrimary,
                      ),
                    ),
                    subtitle: item.type.isOptional
                        ? Text(
                            'Metrik opsional',
                            style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                          )
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: item.visible,
                          onChanged: (v) {
                            setState(() {
                              _items[i] = item.copyWith(visible: v);
                            });
                          },
                        ),
                        ReorderableDragStartListener(
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Icon(Icons.drag_handle_rounded,
                                color: cs.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: FilledButton(
            onPressed: _save,
            child: const Text('Simpan Pengaturan'),
          ),
        ),
      ),
    );
  }
}
