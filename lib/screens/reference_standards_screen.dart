import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ReferenceStandardsScreen extends StatefulWidget {
  final UserProfile initialProfile;

  const ReferenceStandardsScreen({
    super.key,
    required this.initialProfile,
  });

  @override
  State<ReferenceStandardsScreen> createState() =>
      _ReferenceStandardsScreenState();
}

class _ReferenceStandardsScreenState extends State<ReferenceStandardsScreen> {
  late UserProfile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  Future<void> _update(UserProfile next) async {
    await DatabaseHelper.instance.saveProfile(next);
    if (!mounted) return;
    setState(() => _profile = next);
  }

  Widget _tile({
    required IconData icon,
    required String metric,
    required String activeLabel,
    required String activeRange,
    required VoidCallback onTap,
  }) {
    final cs = context.cs;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.border, width: cs.borderWidth),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: cs.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metric,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: cs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeLabel,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeRange,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: cs.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final g = _profile.gender;
    final (_, bmiMax) = HealthClassifier.bmiNormalBand(_profile.bmiStandard);
    final (_, bsFastMax) = HealthClassifier.bloodSugarNormalBand(
      BloodSugarType.puasa,
      _profile.bloodSugarStandard,
    );
    final (uaMin, uaMax) =
        HealthClassifier.uricAcidNormalBand(g, _profile.uricAcidStandard);
    final sgotMax = HealthClassifier.sgotNormalMax(g, _profile.liverStandard);
    final sgptMax = HealthClassifier.sgptNormalMax(g, _profile.liverStandard);
    final (urMin, urMax) =
        HealthClassifier.ureumNormalBand(_profile.kidneyStandard);
    final (crMin, crMax) =
        HealthClassifier.creatinineNormalBand(g, _profile.kidneyStandard);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _profile);
      },
      child: Scaffold(
        backgroundColor: cs.bgBottom,
        appBar: AppBar(
          title: const Text('Standar Rujukan Medis'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context, _profile),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: cs.infoBannerBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.border, width: cs.borderWidth),
              ),
              child: Text(
                'Atur pedoman klinis & metode lab untuk ke-7 metrik sekaligus. Nilai berbasis gender mengikuti profil (${g.label}).',
                style: TextStyle(
                  fontSize: 12.2,
                  color: cs.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _tile(
              icon: Icons.monitor_weight_outlined,
              metric: 'Tinggi & Berat Badan (IMT)',
              activeLabel: _profile.bmiStandard.label,
              activeRange:
                  'Normal 18,5 – ${bmiMax.toStringAsFixed(1).replaceAll('.', ',')} kg/m²',
              onTap: () => showStandardPickerSheet<BmiStandard>(
                context,
                title: 'Standar Rujukan IMT',
                subtitle: 'Pilih klasifikasi IMT sesuai acuan.',
                options: BmiStandard.values,
                selected: _profile.bmiStandard,
                labelOf: (s) => s.label,
                summaryOf: (s) => switch (s) {
                  BmiStandard.kemenkes => 'Normal 18,5–25,0 • Obesitas > 27,0',
                  BmiStandard.whoAsia => 'Normal 18,5–22,9 • Obesitas ≥ 25,0',
                  BmiStandard.whoGlobal => 'Normal 18,5–24,9 • Obesitas ≥ 30,0',
                },
                onSelected: (s) => _update(_profile.copyWith(bmiStandard: s)),
              ),
            ),
            _tile(
              icon: Icons.favorite_border_rounded,
              metric: 'Tekanan Darah',
              activeLabel: _profile.bpStandard.label,
              activeRange: switch (_profile.bpStandard) {
                BpStandard.kemenkesEsc => 'Optimal <120/80 • Hipertensi ≥140/90',
                BpStandard.accAha => 'Normal <120/80 • HT Tahap 1 ≥130/80',
                BpStandard.jnc7 => 'Normal <120/80 • Prehipertensi 120–139/80–89',
              },
              onTap: () => showStandardPickerSheet<BpStandard>(
                context,
                title: 'Pedoman Tekanan Darah',
                subtitle: 'Pilih klasifikasi hipertensi yang diinginkan.',
                options: BpStandard.values,
                selected: _profile.bpStandard,
                labelOf: (s) => s.label,
                summaryOf: (s) => switch (s) {
                  BpStandard.kemenkesEsc =>
                    'Optimal <120/80 • Normal 120–129/80–84 • HT ≥140/90',
                  BpStandard.accAha =>
                    'Normal <120/80 • Meningkat 120–129/<80 • HT1 ≥130/80',
                  BpStandard.jnc7 =>
                    'Normal <120/80 • Prehipertensi 120–139/80–89 • HT ≥140/90',
                },
                onSelected: (s) => _update(_profile.copyWith(bpStandard: s)),
              ),
            ),
            _tile(
              icon: Icons.bloodtype_outlined,
              metric: 'Gula Darah',
              activeLabel: _profile.bloodSugarStandard.label,
              activeRange: 'Puasa Normal 70 – ${bsFastMax.toInt()} mg/dL',
              onTap: () => showStandardPickerSheet<BloodSugarStandard>(
                context,
                title: 'Pedoman Gula Darah',
                subtitle: 'Beda utama pada ambang gula darah puasa.',
                options: BloodSugarStandard.values,
                selected: _profile.bloodSugarStandard,
                labelOf: (s) => s.label,
                summaryOf: (s) => switch (s) {
                  BloodSugarStandard.perkeniAda =>
                    'Puasa 70–99 • Prediabetes 100–125 • Tinggi ≥ 126',
                  BloodSugarStandard.whoIdf =>
                    'Puasa 70–109 • Prediabetes 110–125 • Tinggi ≥ 126',
                },
                onSelected: (s) =>
                    _update(_profile.copyWith(bloodSugarStandard: s)),
              ),
            ),
            _tile(
              icon: Icons.science_outlined,
              metric: 'Kolesterol & Profil Lipid',
              activeLabel: _profile.cholesterolStandard.label,
              activeRange: _profile.cholesterolStandard ==
                      CholesterolStandard.whoEsc
                  ? 'Total <190 • LDL <116 • TG <150 mg/dL'
                  : 'Total <200 • LDL <130 (Opt <100) • TG <150 mg/dL',
              onTap: () => showStandardPickerSheet<CholesterolStandard>(
                context,
                title: 'Pedoman Profil Lipid',
                subtitle: 'Berlaku untuk Total, LDL, dan HDL.',
                options: CholesterolStandard.values,
                selected: _profile.cholesterolStandard,
                labelOf: (s) => s.label,
                summaryOf: (s) => switch (s) {
                  CholesterolStandard.kemenkesAtp3 =>
                    'Total <200 • LDL <130 • HDL ≥40/50 • TG <150',
                  CholesterolStandard.whoEsc =>
                    'Total <190 • LDL <116 • HDL ≥40/45 • TG <150',
                },
                onSelected: (s) =>
                    _update(_profile.copyWith(cholesterolStandard: s)),
              ),
            ),
            _tile(
              icon: Icons.water_drop_outlined,
              metric: 'Asam Urat',
              activeLabel: _profile.uricAcidStandard.label,
              activeRange:
                  'Normal ${uaMin.toStringAsFixed(1).replaceAll('.', ',')} – ${uaMax.toStringAsFixed(1).replaceAll('.', ',')} mg/dL',
              onTap: () => showStandardPickerSheet<UricAcidStandard>(
                context,
                title: 'Standar Rujukan Asam Urat',
                subtitle: 'Sesuaikan dengan metode lab atau POCT.',
                options: UricAcidStandard.values,
                selected: _profile.uricAcidStandard,
                labelOf: (s) => s.label,
                summaryOf: (s) {
                  final (a, b) = HealthClassifier.uricAcidNormalBand(g, s);
                  return 'Normal ${a.toStringAsFixed(1).replaceAll('.', ',')} – ${b.toStringAsFixed(1).replaceAll('.', ',')} mg/dL';
                },
                onSelected: (s) =>
                    _update(_profile.copyWith(uricAcidStandard: s)),
              ),
            ),
            _tile(
              icon: Icons.biotech_outlined,
              metric: 'SGOT & SGPT (Fungsi Hati)',
              activeLabel: _profile.liverStandard.label,
              activeRange:
                  'SGOT ≤ ${sgotMax.toInt()} • SGPT ≤ ${sgptMax.toInt()} U/L',
              onTap: () => showStandardPickerSheet<LiverStandard>(
                context,
                title: 'Standar Lab SGOT & SGPT',
                subtitle: 'Cocokkan dengan kolom nilai rujukan lembar lab.',
                options: LiverStandard.values,
                selected: _profile.liverStandard,
                labelOf: (s) => s.label,
                summaryOf: (s) {
                  final a = HealthClassifier.sgotNormalMax(g, s);
                  final b = HealthClassifier.sgptNormalMax(g, s);
                  return 'SGOT ≤ ${a.toInt()} • SGPT ≤ ${b.toInt()} U/L';
                },
                onSelected: (s) => _update(_profile.copyWith(liverStandard: s)),
              ),
            ),
            _tile(
              icon: Icons.health_and_safety_outlined,
              metric: 'Ureum & Kreatinin (Fungsi Ginjal)',
              activeLabel: _profile.kidneyStandard.label,
              activeRange:
                  'Ureum ${urMin.toInt()}–${urMax.toInt()} • Cr ${crMin.toStringAsFixed(2).replaceAll('.', ',')}–${crMax.toStringAsFixed(2).replaceAll('.', ',')} mg/dL',
              onTap: () => showStandardPickerSheet<KidneyStandard>(
                context,
                title: 'Standar Lab Ureum & Kreatinin',
                subtitle: 'Cocokkan dengan metode Jaffé atau Enzimatik.',
                options: KidneyStandard.values,
                selected: _profile.kidneyStandard,
                labelOf: (s) => s.label,
                summaryOf: (s) {
                  final (u1, u2) = HealthClassifier.ureumNormalBand(s);
                  final (c1, c2) = HealthClassifier.creatinineNormalBand(g, s);
                  return 'Ureum ${u1.toInt()}–${u2.toInt()} • Cr ${c1.toStringAsFixed(2).replaceAll('.', ',')}–${c2.toStringAsFixed(2).replaceAll('.', ',')} mg/dL';
                },
                onSelected: (s) => _update(_profile.copyWith(kidneyStandard: s)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
