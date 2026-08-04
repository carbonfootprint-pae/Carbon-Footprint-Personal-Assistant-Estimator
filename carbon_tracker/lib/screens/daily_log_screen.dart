import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/animations.dart';
import '../widgets/main_shell_tab_controller.dart';

class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({super.key});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  String _transport = 'Car';
  double _distance = 0;
  String _diet = 'Low';
  int _meals = 0;
  final List<String> _habits = [];
  int _bottles = 0;
  int _packaging = 0;
  int _bags = 0;
  final List<String> _plasticGoals = [];
  bool _saved = false;
  DateTime _currentLogDate = DateTime.now();

  // Car sub-mode + passenger count. Only meaningful when
  // _transport == 'Car'. Default to Petrol AC off + 1 passenger.
  String _carSubMode = 'PetrolAcOff';
  int _passengers = 1;

  // Active transport category. Used to filter the mode grid.
  String _category = 'Car';

  // For Carpool mode: 'Bike' | 'Car' | 'Rickshaw'. Mirrored into
  // _carSubMode so the carbon math picks it up.
  String _carpoolVehicle = 'Car';

  /// Car variants. The first column is the persisted key
  /// ([DailyLog.carSubMode]); the second is the display label.
  static const _carSubModes = [
    ('PetrolAcOff', 'Petrol (AC Off)'),
    ('PetrolAcOn', 'Petrol (AC On)'),
    ('Hybrid', 'Hybrid'),
    ('Electric', 'Electric'),
  ];

  /// All available transport modes, grouped by category. Each entry
  /// is (mode, emoji, label).
  static const _modesByCategory = {
    'TwoWheeler': [
      ('Motorcycle', '🏍️', 'Motorcycle'),
      ('Bicycle', '🚲', 'Bicycle'),
    ],
    'Car': [
      ('Car', '🚗', 'Car'),
    ],
    'Public': [
      ('Bus', '🚌', 'Bus'),
      ('ElectricBus', '⚡🚌', 'Electric Bus'),
      ('MetroBus', '🚐', 'Metro / BRT'),
      ('Train', '🚆', 'Train'),
    ],
    'Local': [
      ('Rikshaw', '🛺', 'Rickshaw'),
      ('Carpool', '👥', 'Carpool'),
    ],
  };

  static const _categories = [
    ('TwoWheeler', 'Two-Wheelers'),
    ('Car', 'Cars'),
    ('Public', 'Public Transport'),
    ('Local', 'Local Transport'),
  ];

  static const _habitOptions = [
    ('Turned off lights when leaving rooms', '💡'),
    ('Used reusable items (bottle, cup, etc.)', '♻️'),
    ('Took a shorter shower', '🚿'),
    ('Air-dried clothes instead of dryer', '👕'),
  ];

  static const _plasticGoalOptions = [
    ('Refused plastic straw', '🥤'),
    ('Used own reusable bag', '🛍️'),
    ('Chose non-plastic option', '✨'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLogForDate());
  }

  void _loadLogForDate() {
    final key = AppState.dateKey(_currentLogDate);
    final log = context.read<AppState>().logForDate(key);
    setState(() {
      _transport = log?.transportMode ?? 'Car';
      _carSubMode = log?.carSubMode ?? 'PetrolAcOff';
      _passengers = log?.passengers ?? 1;
      _category = log?.transportCategory ??
          (log != null
              ? categoryFor(log.transportMode)
              : 'Car');
      _carpoolVehicle = log?.carSubMode ?? 'Car';
      _distance = log?.transportDistance ?? 0;
      _diet = log?.dietType ?? 'Low';
      _meals = log?.meals ?? 0;
      _habits
        ..clear()
        ..addAll(log?.completedHabits ?? const []);
      _bottles = log?.bottlesUsed ?? 0;
      _packaging = log?.packagingUsed ?? 0;
      _bags = log?.bagsUsed ?? 0;
      _plasticGoals
        ..clear()
        ..addAll(log?.plasticFreeGoals ?? const []);
      _saved = false;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _currentLogDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (picked == null || picked == _currentLogDate) return;
    setState(() => _currentLogDate = picked);
    _loadLogForDate();
  }

  // ── Computed carbon preview ───────────────────────────────────────────────

  double get _transportCarbon {
    final factor = EmissionFactors.factorFor(_transport, _carSubMode);
    final p = (_transport == 'Car' ||
            (_transport == 'Carpool' &&
                (_carpoolVehicle == 'Car' ||
                    _carpoolVehicle == 'Rickshaw')))
        ? (_passengers < 1 ? 1 : _passengers)
        : 1;
    return _distance * factor / p;
  }

  double get _dietCarbon {
    double perMeal;
    switch (_diet) {
      case 'Low': perMeal = EmissionFactors.mealLow; break;
      case 'High': perMeal = EmissionFactors.mealHigh; break;
      default: perMeal = EmissionFactors.mealMedium;
    }
    return perMeal * _meals;
  }

  int get _plasticGrams =>
      (_bottles * EmissionFactors.bottleGrams) +
      (_packaging * EmissionFactors.packagingGrams) +
      (_bags * EmissionFactors.bagGrams);

  String get _dateLabel {
    final d = _currentLogDate;
    return '${d.month.toString().padLeft(2,'0')}/${d.day.toString().padLeft(2,'0')}/${d.year}';
  }

  // ── Save ─────────────────────────────────────────────────────────────────

  void _save() {
    final state = context.read<AppState>();
    state.saveDailyLog(DailyLog(
      date: AppState.dateKey(_currentLogDate),
      transportMode: _transport,
      transportCategory: _category,
      carSubMode: _transport == 'Car' || _transport == 'Carpool'
          ? _carSubMode
          : null,
      passengers: _passengers,
      transportDistance: _distance,
      dietType: _diet,
      meals: _meals,
      completedHabits: List.from(_habits),
      bottlesUsed: _bottles,
      packagingUsed: _packaging,
      bagsUsed: _bags,
      plasticFreeGoals: List.from(_plasticGoals),
    ));
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Daily Log Saved Successfully'),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 3),
      ),
    );
    // Switch to the Dashboard tab so the user sees their updated
    // weekly/monthly numbers immediately. The Dashboard reads the
    // justSavedDailyLog flag to show a confirmation snackbar.
    state.markJustSaved();
    MainShellTabControllerProvider.of(context).goTo(0);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Header
          _Header(date: _dateLabel, onTap: _pickDate),

          // Live carbon preview banner
          FadeInSlide(
            delay: const Duration(milliseconds: 60),
            child: _CarbonBanner(
              transportCarbon: _transportCarbon,
              dietCarbon: _dietCarbon,
              plasticGrams: _plasticGrams,
            ),
          ),

          // Transportation
          FadeInSlide(
            delay: const Duration(milliseconds: 120),
            child: _SectionCard(
            icon: '🚗', iconBg: AppColors.blueLight, iconColor: AppColors.blue,
            title: 'Transportation', subtitle: 'Mode and distance traveled',
            child: Column(
              children: [
                // Category tab bar
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.map((c) {
                      final sel = _category == c.$1;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _category = c.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: sel
                                    ? AppColors.primary
                                    : AppColors.divider,
                              ),
                            ),
                            child: Text(
                              c.$2,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: sel
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: sel
                                    ? Colors.white
                                    : AppColors.textMedium,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                // Mode grid for the active category
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.2,
                  children: (_modesByCategory[_category] ?? const [])
                      .map((m) {
                    final sel = _transport == m.$1;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _transport = m.$1;
                        if (m.$1 == 'Car') {
                          if (_carSubMode.isEmpty) {
                            _carSubMode = 'PetrolAcOff';
                          }
                        } else if (m.$1 == 'Carpool') {
                          _carpoolVehicle =
                              _carpoolVehicle.isEmpty
                                  ? 'Car'
                                  : _carpoolVehicle;
                          _carSubMode = _carpoolVehicle;
                        } else {
                          _carSubMode = '';
                        }
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          color: sel
                              ? AppColors.primaryLight
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: sel
                                ? AppColors.primary
                                : AppColors.divider,
                            width: sel ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(m.$2,
                                style: const TextStyle(fontSize: 22)),
                            const SizedBox(height: 4),
                            Text(
                              m.$3,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                color: sel
                                    ? AppColors.primaryDark
                                    : AppColors.textMedium,
                                fontWeight: sel
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                _SliderRow(
                  label: 'Distance (km)',
                  value: '${_distance.round()} km',
                  child: Slider(
                    value: _distance,
                    min: 0, max: 200,
                    activeColor: AppColors.blue,
                    inactiveColor: AppColors.divider,
                    onChanged: (v) => setState(() => _distance = v),
                  ),
                ),
                if (_transport == 'Car') ...[
                  const SizedBox(height: 14),
                  const _FieldLabelSmall('Car type'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _carSubModes.map((m) {
                      final sel = _carSubMode == m.$1;
                      return GestureDetector(
                        onTap: () => setState(() => _carSubMode = m.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel
                                ? AppColors.primaryLight
                                : AppColors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.divider,
                              width: sel ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            m.$2,
                            style: TextStyle(
                              fontSize: 12,
                              color: sel
                                  ? AppColors.primaryDark
                                  : AppColors.textMedium,
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (_transport == 'Carpool') ...[
                  const SizedBox(height: 14),
                  const _FieldLabelSmall('Vehicle type'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      ('Bike', '🏍️ Bike'),
                      ('Car', '🚗 Car'),
                      ('Rickshaw', '🛺 Rickshaw'),
                    ].map((m) {
                      final sel = _carpoolVehicle == m.$1;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _carpoolVehicle = m.$1;
                          _carSubMode = m.$1;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel
                                ? AppColors.primaryLight
                                : AppColors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.divider,
                              width: sel ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            m.$2,
                            style: TextStyle(
                              fontSize: 12,
                              color: sel
                                  ? AppColors.primaryDark
                                  : AppColors.textMedium,
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (_transport == 'Bicycle') ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('🌱', style: TextStyle(fontSize: 14)),
                        SizedBox(width: 6),
                        Text(
                          'Zero emissions!',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_transport == 'Car' ||
                    (_transport == 'Carpool' &&
                        (_carpoolVehicle == 'Car' ||
                            _carpoolVehicle == 'Rickshaw'))) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.person_outline,
                          size: 16, color: AppColors.textMedium),
                      const SizedBox(width: 6),
                      const Text(
                        'Number of Passengers',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textMedium),
                      ),
                      const Spacer(),
                      _Stepper(
                        value: _passengers,
                        min: 1,
                        max: 8,
                        onChange: (v) =>
                            setState(() => _passengers = v),
                      ),
                    ],
                  ),
                ],
                _EmissionHint('${_transportCarbon.toStringAsFixed(2)} kg CO₂ from transport'),
              ],
            ),
          ),
          ),

          // Diet
          FadeInSlide(
            delay: const Duration(milliseconds: 180),
            child: _SectionCard(
            icon: '🍽️', iconBg: AppColors.greenLight, iconColor: AppColors.primary,
            title: 'Diet', subtitle: 'What you ate today',
            child: Column(
              children: [
                Row(
                  children: [
                    _DietOption('Low', 'Plant-based', '🥗', _diet == 'Low', () => setState(() => _diet = 'Low')),
                    const SizedBox(width: 10),
                    _DietOption('Medium', 'Veg/Poultry', '🍱', _diet == 'Medium', () => setState(() => _diet = 'Medium')),
                    const SizedBox(width: 10),
                    _DietOption('High', 'Meat-heavy', '🥩', _diet == 'High', () => setState(() => _diet = 'High')),
                  ],
                ),
                const SizedBox(height: 14),
                _SliderRow(
                  label: 'Number of meals',
                  value: '$_meals',
                  child: Slider(
                    value: _meals.toDouble(),
                    min: 0, max: 8, divisions: 8,
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.divider,
                    onChanged: (v) => setState(() => _meals = v.round()),
                  ),
                ),
                _EmissionHint('${_dietCarbon.toStringAsFixed(2)} kg CO₂ from diet'),
              ],
            ),
          ),
          ),

          // Daily Habits
          _SectionCard(
            icon: '✅', iconBg: AppColors.primaryLight, iconColor: AppColors.primary,
            title: 'Daily Habits', subtitle: 'Small actions that make a difference',
            child: Column(
              children: _habitOptions.map((h) {
                final sel = _habits.contains(h.$1);
                return _CheckTile(
                  emoji: h.$2,
                  label: h.$1,
                  selected: sel,
                  onTap: () => setState(() => sel ? _habits.remove(h.$1) : _habits.add(h.$1)),
                );
              }).toList(),
            ),
          ),

          // Single-Use Plastic
          _SectionCard(
            icon: '🗑️', iconBg: const Color(0xFFFBE9E7), iconColor: AppColors.orange,
            title: 'Single-Use Plastic', subtitle: 'Track plastic items used',
            child: Column(
              children: [
                _PlasticCounter('🍾 Bottles', '(~${EmissionFactors.bottleGrams}g each)', _bottles,
                    (v) => setState(() => _bottles = v)),
                const SizedBox(height: 10),
                _PlasticCounter('📦 Packaging', '(~${EmissionFactors.packagingGrams}g each)', _packaging,
                    (v) => setState(() => _packaging = v)),
                const SizedBox(height: 10),
                _PlasticCounter('🛍️ Bags', '(~${EmissionFactors.bagGrams}g each)', _bags,
                    (v) => setState(() => _bags = v)),
                const SizedBox(height: 8),
                _EmissionHint('Total plastic: $_plasticGrams g'),
              ],
            ),
          ),

          // Plastic-Free Goals
          _SectionCard(
            icon: '🚫', iconBg: const Color(0xFFE0F2F1), iconColor: const Color(0xFF00897B),
            title: 'Plastic-Free Goals', subtitle: 'Did you avoid plastic today?',
            child: Column(
              children: _plasticGoalOptions.map((g) {
                final sel = _plasticGoals.contains(g.$1);
                return _CheckTile(
                  emoji: g.$2,
                  label: g.$1,
                  selected: sel,
                  onTap: () => setState(() => sel ? _plasticGoals.remove(g.$1) : _plasticGoals.add(g.$1)),
                  selectedColor: const Color(0xFFE0F2F1),
                  selectedBorder: const Color(0xFF00897B),
                );
              }).toList(),
            ),
          ),

          // Save button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            child: PressScale(
              onPressed: _save,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                height: 52,
                decoration: BoxDecoration(
                  color: _saved ? const Color(0xFF2E7D32) : AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _saved
                        ? const Row(
                            key: ValueKey('saved'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle, color: Colors.white),
                              SizedBox(width: 8),
                              Text('Saved!',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                            ],
                          )
                        : const Text(
                            'Save Daily Log',
                            key: ValueKey('save'),
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _FieldLabelSmall extends StatelessWidget {
  final String text;
  const _FieldLabelSmall(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.textMedium,
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChange;
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Btn(
            icon: Icons.remove,
            enabled: value > min,
            onTap: () => onChange(value - 1),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          _Btn(
            icon: Icons.add,
            enabled: value < max,
            onTap: () => onChange(value + 1),
          ),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  const _Btn({required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(8),
        color: Colors.transparent,
        child: Icon(
          icon,
          size: 18,
          color: enabled ? AppColors.textMedium : AppColors.divider,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String date;
  final VoidCallback onTap;
  const _Header({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily Log', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
          Text('Track your daily activities', style: TextStyle(fontSize: 13, color: AppColors.textMedium)),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textMedium),
                  const SizedBox(width: 6),
                  Text(date, style: TextStyle(fontSize: 13, color: AppColors.textMedium)),
                  const SizedBox(width: 6),
                  const Icon(Icons.calendar_month_outlined, size: 14, color: AppColors.textMedium),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarbonBanner extends StatelessWidget {
  final double transportCarbon;
  final double dietCarbon;
  final int plasticGrams;
  const _CarbonBanner({required this.transportCarbon, required this.dietCarbon, required this.plasticGrams});

  @override
  Widget build(BuildContext context) {
    final total = transportCarbon + dietCarbon;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF43A047), Color(0xFF66BB6A)]),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Today\'s Estimated Carbon', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11, letterSpacing: 0.5)),
                CountUp(
                  value: total,
                  decimals: 2,
                  duration: const Duration(milliseconds: 600),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  suffix: ' kg CO₂',
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _MiniStat('🚗', '${transportCarbon.toStringAsFixed(2)} kg'),
              _MiniStat('🍽️', '${dietCarbon.toStringAsFixed(2)} kg'),
              _MiniStat('🛍️', '${plasticGrams}g plastic'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String emoji;
  final String value;
  const _MiniStat(this.emoji, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 12)),
        const SizedBox(width: 4),
        Text(value, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11)),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String icon, title, subtitle;
  final Color iconBg, iconColor;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
                child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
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
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget child;
  const _SliderRow({required this.label, required this.value, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 13, color: AppColors.textMedium)),
            Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMedium)),
          ],
        ),
        child,
      ],
    );
  }
}

class _EmissionHint extends StatelessWidget {
  final String text;
  const _EmissionHint(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.eco_outlined, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(fontSize: 11, color: AppColors.primaryDark, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  final String emoji, label;
  final bool selected;
  final VoidCallback onTap;
  final Color? selectedColor;
  final Color? selectedBorder;

  const _CheckTile({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedColor,
    this.selectedBorder,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selectedColor ?? AppColors.primaryLight;
    final border = selectedBorder ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? bg : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? border : AppColors.divider, width: selected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: AppColors.textMedium))),
            if (selected) Icon(Icons.check_circle, color: border, size: 20),
          ],
        ),
      ),
    );
  }
}

class _DietOption extends StatelessWidget {
  final String type, label, emoji;
  final bool selected;
  final VoidCallback onTap;

  const _DietOption(this.type, this.label, this.emoji, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? AppColors.primary : AppColors.divider, width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(type, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? AppColors.primaryDark : AppColors.textMedium)),
              Text(label, style: TextStyle(fontSize: 10, color: AppColors.textLight)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlasticCounter extends StatelessWidget {
  final String label, hint;
  final int value;
  final void Function(int) onChange;

  const _PlasticCounter(this.label, this.hint, this.value, this.onChange);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(fontSize: 13, color: AppColors.textMedium, fontWeight: FontWeight.w500)),
            const SizedBox(width: 6),
            Text(hint, style: TextStyle(fontSize: 11, color: AppColors.textLight)),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              Expanded(child: Text('$value', style: TextStyle(fontSize: 16, color: AppColors.textMedium, fontWeight: FontWeight.w500))),
              GestureDetector(
                onTap: () { if (value > 0) onChange(value - 1); },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(6)),
                  child: const Icon(Icons.remove, size: 16, color: AppColors.textMedium),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => onChange(value + 1),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(6)),
                  child: const Icon(Icons.add, size: 16, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
