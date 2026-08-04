import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/animations.dart';

class ExtraInputScreen extends StatefulWidget {
  const ExtraInputScreen({super.key});

  @override
  State<ExtraInputScreen> createState() => _ExtraInputScreenState();
}

class _ExtraInputScreenState extends State<ExtraInputScreen> {
  // Energy
  final _elecCtrl = TextEditingController();
  final _gasCtrl = TextEditingController();
  bool _energySaved = false;

  // Flight
  bool _roundTrip = true;
  double _flightHours = 1.0;
  bool _flightAdded = false;
  DateTime _currentFlightDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    final ed = context.read<AppState>().energyData;
    _elecCtrl.text = ed.electricityKwh == 0 ? '' : ed.electricityKwh.toStringAsFixed(0);
    _gasCtrl.text = ed.gasKwh == 0 ? '' : ed.gasKwh.toStringAsFixed(0);
    _elecCtrl.addListener(() => setState(() {}));
    _gasCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _elecCtrl.dispose();
    _gasCtrl.dispose();
    super.dispose();
  }

  // ── Live energy carbon preview ───────────────────────────────────────────

  double get _elecKwh => double.tryParse(_elecCtrl.text) ?? 0;
  double get _gasKwh => double.tryParse(_gasCtrl.text) ?? 0;
  double get _monthlyEnergyCO2 =>
      (_elecKwh * EmissionFactors.electricity) + (_gasKwh * EmissionFactors.gas);
  double get _dailyEnergyCO2 => _monthlyEnergyCO2 / 30;

  // ── Live flight carbon preview ───────────────────────────────────────────

  double get _flightCO2 {
    final base = _flightHours * EmissionFactors.flightPerHour;
    return _roundTrip ? base * 2 : base;
  }

  String get _flightDateLabel {
    final d = _currentFlightDate;
    return '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}/${d.year}';
  }

  Future<void> _pickFlightDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _currentFlightDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (picked == null || picked == _currentFlightDate) return;
    setState(() => _currentFlightDate = picked);
  }

  void _saveEnergy() {
    context.read<AppState>().saveEnergyData(EnergyData(electricityKwh: _elecKwh, gasKwh: _gasKwh));
    setState(() => _energySaved = true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Energy saved! Monthly CO₂: ${_monthlyEnergyCO2.toStringAsFixed(1)} kg'),
      backgroundColor: AppColors.orange,
      duration: const Duration(seconds: 3),
    ));
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _energySaved = false);
    });
  }

  void _addFlight() {
    context.read<AppState>().addFlight(FlightData(
      date: _currentFlightDate.toIso8601String(),
      isRoundTrip: _roundTrip,
      durationHours: _flightHours,
    ));
    setState(() => _flightAdded = true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Flight logged! CO₂: ${_flightCO2.toStringAsFixed(1)} kg'),
      backgroundColor: AppColors.blue,
      duration: const Duration(seconds: 3),
    ));
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _flightAdded = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final savedFlights = context.watch<AppState>().flights;

    return SingleChildScrollView(
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Extra Inputs', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                Text('Occasional entries for energy and flights', style: TextStyle(fontSize: 13, color: AppColors.textMedium)),
              ],
            ),
          ),

          // Energy card
          FadeInSlide(
            child: _card(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHead('⚡', 'Home Energy (Monthly)', 'Update from your utility bills', AppColors.orange, AppColors.orangeLight),
              const SizedBox(height: 18),

              _fieldLabel('Electricity (kWh per month)'),
              const SizedBox(height: 8),
              TextField(
                controller: _elecCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: const InputDecoration(hintText: '0', suffixText: 'kWh'),
              ),
              const SizedBox(height: 4),
              Text('Check your electricity bill for monthly usage', style: TextStyle(fontSize: 11, color: AppColors.textLight)),

              const SizedBox(height: 14),
              _fieldLabel('Gas (kWh per month) - Optional'),
              const SizedBox(height: 8),
              TextField(
                controller: _gasCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: const InputDecoration(hintText: '0', suffixText: 'kWh'),
              ),

              if (_elecKwh > 0 || _gasKwh > 0) ...[
                const SizedBox(height: 14),
                _CarbonPreviewBox(
                  rows: [
                    (label: 'Monthly CO₂', value: CountUp(value: _monthlyEnergyCO2, decimals: 2, suffix: ' kg'), emphasize: false),
                    (label: 'Daily share', value: CountUp(value: _dailyEnergyCO2, decimals: 3, suffix: ' kg/day'), emphasize: false),
                    (label: 'Electricity', value: CountUp(value: _elecKwh * EmissionFactors.electricity, decimals: 2, suffix: ' kg'), emphasize: false),
                    if (_gasKwh > 0) (label: 'Gas', value: CountUp(value: _gasKwh * EmissionFactors.gas, decimals: 2, suffix: ' kg'), emphasize: false),
                  ],
                ),
              ],

              const SizedBox(height: 18),
              PressScale(
                onPressed: _saveEnergy,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _energySaved ? AppColors.primaryDark : AppColors.orange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        _energySaved ? 'Saved! ✓' : 'Save Energy Data',
                        key: ValueKey(_energySaved),
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )),
          ),

          // Flight tracker card
          FadeInSlide(
            delay: const Duration(milliseconds: 80),
            child: _card(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHead('✈️', 'Flight Tracker', 'Log occasional flights', AppColors.blue, AppColors.blueLight),
              const SizedBox(height: 18),

              _fieldLabel('Flight Date'),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickFlightDate,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textMedium),
                      const SizedBox(width: 8),
                      Text(_flightDateLabel, style: TextStyle(fontSize: 14, color: AppColors.textMedium)),
                      const Spacer(),
                      const Icon(Icons.calendar_month_outlined, size: 16, color: AppColors.textLight),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              _fieldLabel('Trip Type'),
              const SizedBox(height: 8),
              Row(
                children: [
                  _TripTypeOption('☁️', 'One-way', !_roundTrip, () => setState(() => _roundTrip = false)),
                  const SizedBox(width: 12),
                  _TripTypeOption('🔄', 'Round-trip', _roundTrip, () => setState(() => _roundTrip = true)),
                ],
              ),

              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _fieldLabel('Flight Duration (hours)'),
                  Text('${_flightHours.toStringAsFixed(1)}h', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMedium)),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppColors.blue, thumbColor: AppColors.blue,
                  inactiveTrackColor: AppColors.divider, trackHeight: 3,
                ),
                child: Slider(
                  value: _flightHours, min: 0.5, max: 22,
                  divisions: 43,
                  onChanged: (v) => setState(() => _flightHours = (v * 2).round() / 2),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('0.5h', style: TextStyle(fontSize: 11, color: AppColors.textLight)),
                  Text('10h', style: TextStyle(fontSize: 11, color: AppColors.textLight)),
                  Text('22h', style: TextStyle(fontSize: 11, color: AppColors.textLight)),
                ],
              ),

              const SizedBox(height: 14),
              _CarbonPreviewBox(
                rows: [
                  (label: 'Estimated CO₂', value: CountUp(value: _flightCO2, decimals: 1, suffix: ' kg CO₂'), emphasize: true),
                  (label: 'Distance ~', value: Text('${(_flightHours * 775).toStringAsFixed(0)} km${_roundTrip ? ' × 2' : ''}'), emphasize: false),
                  (label: 'Factor', value: Text('${EmissionFactors.flightPerHour} kg CO₂/hr (economy)'), emphasize: false),
                ],
                primary: true,
              ),

              const SizedBox(height: 16),
              PressScale(
                onPressed: _addFlight,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _flightAdded ? AppColors.primaryDark : AppColors.blue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Row(
                        key: ValueKey(_flightAdded),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_flightAdded ? Icons.check : Icons.add, color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            _flightAdded ? 'Flight Added!' : 'Add Flight',
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )),
          ),

          // Logged flights
          if (savedFlights.isNotEmpty)
            _card(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('✈️', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text('Logged Flights (${savedFlights.length})', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                ]),
                const SizedBox(height: 12),
                ...savedFlights.map((f) {
                  final d = DateTime.tryParse(f.date);
                  final label = d != null ? '${d.month}/${d.day}/${d.year}' : f.date;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.blueLight, borderRadius: BorderRadius.circular(10)),
                    child: Row(
                      children: [
                        const Text('✈️', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 10),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${f.durationHours.toStringAsFixed(1)}h · ${f.isRoundTrip ? "Round-trip" : "One-way"}',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primaryDark)),
                            Text(label, style: TextStyle(fontSize: 11, color: AppColors.textLight)),
                          ],
                        )),
                        Text('${f.carbonKg.toStringAsFixed(1)} kg CO₂',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.blue)),
                      ],
                    ),
                  );
                }),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Total flight CO₂: ${savedFlights.fold(0.0, (a, f) => a + f.carbonKg).toStringAsFixed(1)} kg',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                  ),
                ),
              ],
            )),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: child,
    );
  }

  Widget _sectionHead(String emoji, String title, String subtitle, Color iconColor, Color iconBg) {
    return Row(
      children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
          child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
            Text(subtitle, style: TextStyle(fontSize: 11, color: AppColors.textLight)),
          ],
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) {
    return Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMedium));
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _CarbonPreviewBox extends StatelessWidget {
  final List<({String label, Widget value, bool emphasize})> rows;
  final bool primary;
  const _CarbonPreviewBox({required this.rows, this.primary = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: primary ? AppColors.blueLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primary ? AppColors.blue.withValues(alpha: 0.3) : AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows.map((r) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(r.label, style: TextStyle(fontSize: 12, color: AppColors.textMedium)),
              DefaultTextStyle.merge(
                style: TextStyle(
                  fontSize: r.emphasize ? 16 : 12,
                  fontWeight: r.emphasize ? FontWeight.w800 : FontWeight.w600,
                  color: primary ? AppColors.blue : AppColors.primaryDark,
                ),
                child: r.value,
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

class _TripTypeOption extends StatelessWidget {
  final String emoji, label;
  final bool selected;
  final VoidCallback onTap;
  const _TripTypeOption(this.emoji, this.label, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.blueLight : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? AppColors.blue : AppColors.divider, width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 13, color: selected ? AppColors.blue : AppColors.textMedium, fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }
}
