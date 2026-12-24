/// Supported sports / activity types for workouts.
enum SportType {
  strength,
  running,
  cycling,
  swimming,
  climbing,
  yoga,
  hiking,
  boxing,
  crossfit,
  football,
  basketball,
  tennis,
  rowing,
  skiing,
  other,
}

extension SportTypeX on SportType {
  String get title {
    switch (this) {
      case SportType.strength:
        return 'Силовая';
      case SportType.running:
        return 'Бег';
      case SportType.cycling:
        return 'Велосипед';
      case SportType.swimming:
        return 'Бассейн / Плавание';
      case SportType.climbing:
        return 'Скалолазание';
      case SportType.yoga:
        return 'Йога';
      case SportType.hiking:
        return 'Хайкинг';
      case SportType.boxing:
        return 'Бокс / Единоборства';
      case SportType.crossfit:
        return 'Кроссфит';
      case SportType.football:
        return 'Футбол';
      case SportType.basketball:
        return 'Баскетбол';
      case SportType.tennis:
        return 'Теннис';
      case SportType.rowing:
        return 'Гребля';
      case SportType.skiing:
        return 'Лыжи';
      case SportType.other:
        return 'Другое';
    }
  }

  String get emoji {
    switch (this) {
      case SportType.strength:
        return '🏋️';
      case SportType.running:
        return '🏃';
      case SportType.cycling:
        return '🚴';
      case SportType.swimming:
        return '🏊';
      case SportType.climbing:
        return '🧗';
      case SportType.yoga:
        return '🧘';
      case SportType.hiking:
        return '🥾';
      case SportType.boxing:
        return '🥊';
      case SportType.crossfit:
        return '⚡';
      case SportType.football:
        return '⚽';
      case SportType.basketball:
        return '🏀';
      case SportType.tennis:
        return '🎾';
      case SportType.rowing:
        return '🚣';
      case SportType.skiing:
        return '⛷️';
      case SportType.other:
        return '🎯';
    }
  }

  /// Approximate MET (metabolic equivalent) for calorie estimation.
  double get met {
    switch (this) {
      case SportType.strength:
        return 6.0;
      case SportType.running:
        return 9.8;
      case SportType.cycling:
        return 8.0;
      case SportType.swimming:
        return 8.3;
      case SportType.climbing:
        return 8.0;
      case SportType.yoga:
        return 3.0;
      case SportType.hiking:
        return 6.0;
      case SportType.boxing:
        return 10.0;
      case SportType.crossfit:
        return 8.5;
      case SportType.football:
        return 8.0;
      case SportType.basketball:
        return 8.0;
      case SportType.tennis:
        return 7.3;
      case SportType.rowing:
        return 7.0;
      case SportType.skiing:
        return 7.0;
      case SportType.other:
        return 5.0;
    }
  }

  /// Which stats this sport primarily trains.
  Map<String, double> get statGains {
    switch (this) {
      case SportType.strength:
        return {'strength': 0.8, 'discipline': 0.3};
      case SportType.running:
        return {'endurance': 0.9, 'consistency': 0.3};
      case SportType.cycling:
        return {'endurance': 0.8, 'focus': 0.2};
      case SportType.swimming:
        return {'endurance': 0.7, 'strength': 0.3, 'focus': 0.2};
      case SportType.climbing:
        return {'strength': 0.6, 'focus': 0.5, 'discipline': 0.3};
      case SportType.yoga:
        return {'focus': 0.7, 'discipline': 0.4};
      case SportType.hiking:
        return {'endurance': 0.6, 'consistency': 0.3};
      case SportType.boxing:
        return {'strength': 0.5, 'endurance': 0.5, 'focus': 0.3};
      case SportType.crossfit:
        return {'strength': 0.5, 'endurance': 0.5, 'discipline': 0.3};
      case SportType.football:
        return {'endurance': 0.6, 'strength': 0.3};
      case SportType.basketball:
        return {'endurance': 0.6, 'focus': 0.3};
      case SportType.tennis:
        return {'endurance': 0.5, 'focus': 0.4};
      case SportType.rowing:
        return {'strength': 0.5, 'endurance': 0.5};
      case SportType.skiing:
        return {'endurance': 0.6, 'strength': 0.3};
      case SportType.other:
        return {'discipline': 0.4, 'consistency': 0.3};
    }
  }

  static SportType fromString(String? value) {
    return SportType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SportType.other,
    );
  }
}

/// Estimate calories burned.
/// Formula: MET × bodyWeightKg × durationHours
int estimateCalories({
  required SportType sport,
  required int durationMinutes,
  double bodyWeightKg = 75,
}) {
  final hours = durationMinutes / 60.0;
  return (sport.met * bodyWeightKg * hours).round();
}
