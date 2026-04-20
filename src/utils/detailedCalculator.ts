import type { UserProfile, DailyEntry, FlightEntry } from '../types';

/**
 * Comprehensive CO2 and Plastic Calculator
 * Handles detailed transport, diet, habits, and plastic tracking
 */

// CO2 emission factors (kg CO2 per km)
const TRANSPORT_EMISSION_FACTORS = {
  car: 0.192, // average petrol car
  bus: 0.089,
  train: 0.041,
  bike: 0,
  walk: 0,
  none: 0,
};

// Diet emission factors (kg CO2 per day)
const DIET_EMISSION_FACTORS = {
  low: 3.5, // plant-based
  medium: 5.5, // vegetarian/poultry
  high: 9.5, // meat-heavy
};

// Habit savings (kg CO2 per action)
const HABIT_SAVINGS = {
  turnedOffLights: 0.5,
  usedReusableItems: 0.3,
  shorterShower: 0.4,
  airDriedClothes: 0.6,
};

// Plastic weight factors (grams)
const PLASTIC_WEIGHTS = {
  bottle: 30, // PET bottle
  packaging: 50, // average packaging
  bag: 8, // single-use plastic bag
};

// Plastic-free goal savings (grams)
const PLASTIC_FREE_SAVINGS = {
  refusedStraw: 5,
  usedOwnBag: 8,
  choseNonPlastic: 25,
};

// Flight emission factor (kg CO2 per hour)
const FLIGHT_EMISSION_FACTOR = 250; // average commercial flight

/**
 * Calculate daily CO2 based on detailed inputs
 */
export function calculateDetailedDailyCO2(
  transport: { mode: 'car' | 'bus' | 'train' | 'bike' | 'walk' | 'none'; distanceKm: number },
  diet: { impact: 'low' | 'medium' | 'high'; servings?: number },
  habits: {
    turnedOffLights: boolean;
    usedReusableItems: boolean;
    shorterShower: boolean;
    airDriedClothes: boolean;
  },
  monthlyEnergyKwh: number = 0,
  householdSize: number = 1
): { transportation: number; energy: number; food: number; total: number } {
  // Transportation
  const transportCO2 = transport.distanceKm * TRANSPORT_EMISSION_FACTORS[transport.mode];

  // Energy (monthly average divided by 30 days, then by household size)
  const energyCO2 = monthlyEnergyKwh > 0 
    ? (monthlyEnergyKwh * 0.475) / 30 / householdSize // 0.475 kg CO2 per kWh
    : 8; // default if not provided

  // Diet
  let dietCO2 = DIET_EMISSION_FACTORS[diet.impact];
  if (diet.servings) {
    // Adjust based on servings (2-3 is average)
    const servingMultiplier = diet.servings / 2.5;
    dietCO2 *= servingMultiplier;
  }

  // Subtract habit savings
  let habitSavings = 0;
  if (habits.turnedOffLights) habitSavings += HABIT_SAVINGS.turnedOffLights;
  if (habits.usedReusableItems) habitSavings += HABIT_SAVINGS.usedReusableItems;
  if (habits.shorterShower) habitSavings += HABIT_SAVINGS.shorterShower;
  if (habits.airDriedClothes) habitSavings += HABIT_SAVINGS.airDriedClothes;

  const totalCO2 = Math.max(0, transportCO2 + energyCO2 + dietCO2 - habitSavings);

  return {
    transportation: Math.round(transportCO2 * 10) / 10,
    energy: Math.round(energyCO2 * 10) / 10,
    food: Math.round(dietCO2 * 10) / 10,
    total: Math.round(totalCO2 * 10) / 10,
  };
}

/**
 * Calculate plastic usage
 */
export function calculatePlastic(
  plastic: { bottles: number; packaging: number; bags: number },
  plasticFreeGoals: { refusedStraw: boolean; usedOwnBag: boolean; choseNonPlastic: boolean }
): { total: number; avoided: number } {
  // Total plastic used
  const totalPlastic =
    plastic.bottles * PLASTIC_WEIGHTS.bottle +
    plastic.packaging * PLASTIC_WEIGHTS.packaging +
    plastic.bags * PLASTIC_WEIGHTS.bag;

  // Plastic avoided
  let avoided = 0;
  if (plasticFreeGoals.refusedStraw) avoided += PLASTIC_FREE_SAVINGS.refusedStraw;
  if (plasticFreeGoals.usedOwnBag) avoided += PLASTIC_FREE_SAVINGS.usedOwnBag;
  if (plasticFreeGoals.choseNonPlastic) avoided += PLASTIC_FREE_SAVINGS.choseNonPlastic;

  return {
    total: Math.round(totalPlastic),
    avoided: Math.round(avoided),
  };
}

/**
 * Calculate flight emissions
 */
export function calculateFlightCO2(
  tripType: 'one-way' | 'round-trip',
  durationHours: number
): number {
  const multiplier = tripType === 'round-trip' ? 2 : 1;
  return Math.round(durationHours * FLIGHT_EMISSION_FACTOR * multiplier);
}

/**
 * Calculate weekly/monthly summary
 */
export function calculatePeriodSummary(
  entries: DailyEntry[],
  flights: FlightEntry[],
  period: 'week' | 'month'
) {
  if (entries.length === 0) {
    return {
      totalCO2: 0,
      breakdown: { transportation: 0, energy: 0, food: 0, flights: 0 },
      totalPlastic: 0,
      totalPlasticAvoided: 0,
      averagePerDay: 0,
      daysLogged: 0,
      habitsCompleted: 0,
      plasticFreeStreak: 0,
    };
  }

  // Calculate CO2 totals
  const totals = entries.reduce(
    (acc, entry) => ({
      transportation: acc.transportation + entry.calculatedCO2.transportation,
      energy: acc.energy + entry.calculatedCO2.energy,
      food: acc.food + entry.calculatedCO2.food,
      plastic: acc.plastic + entry.calculatedPlastic.total,
      plasticAvoided: acc.plasticAvoided + entry.calculatedPlastic.avoided,
    }),
    { transportation: 0, energy: 0, food: 0, plastic: 0, plasticAvoided: 0 }
  );

  // Add flight emissions
  const flightCO2 = flights.reduce((sum, f) => sum + f.calculatedCO2, 0);

  // Count habits completed
  const habitsCompleted = entries.reduce((sum, entry) => {
    const h = entry.habits;
    return (
      sum +
      (h.turnedOffLights ? 1 : 0) +
      (h.usedReusableItems ? 1 : 0) +
      (h.shorterShower ? 1 : 0) +
      (h.airDriedClothes ? 1 : 0)
    );
  }, 0);

  // Calculate plastic-free streak
  const sorted = [...entries].sort((a, b) => b.date.localeCompare(a.date));
  let streak = 0;
  for (const entry of sorted) {
    const goals = entry.plasticFreeGoals;
    const hasAnyGoal = goals.refusedStraw || goals.usedOwnBag || goals.choseNonPlastic;
    if (hasAnyGoal) {
      streak++;
    } else {
      break;
    }
  }

  const totalCO2 = totals.transportation + totals.energy + totals.food + flightCO2;

  return {
    totalCO2: Math.round(totalCO2),
    breakdown: {
      transportation: Math.round(totals.transportation),
      energy: Math.round(totals.energy),
      food: Math.round(totals.food),
      flights: Math.round(flightCO2),
    },
    totalPlastic: totals.plastic,
    totalPlasticAvoided: totals.plasticAvoided,
    averagePerDay: Math.round(totalCO2 / entries.length),
    daysLogged: entries.length,
    habitsCompleted,
    plasticFreeStreak: streak,
  };
}

/**
 * Get trend comparison
 */
export function getTrendComparison(
  currentPeriod: { totalCO2: number; daysLogged: number },
  previousPeriod: { totalCO2: number; daysLogged: number }
): {
  percentageChange: number;
  isImproving: boolean;
  message: string;
  emoji: string;
} {
  if (previousPeriod.daysLogged === 0 || currentPeriod.daysLogged === 0) {
    return {
      percentageChange: 0,
      isImproving: false,
      message: 'Keep logging daily to track your progress',
      emoji: '📊',
    };
  }

  const currentAvg = currentPeriod.totalCO2 / currentPeriod.daysLogged;
  const previousAvg = previousPeriod.totalCO2 / previousPeriod.daysLogged;

  const change = previousAvg - currentAvg;
  const percentageChange = Math.round((change / previousAvg) * 100);
  const isImproving = change > 0;

  let message = '';
  let emoji = '';

  if (Math.abs(percentageChange) < 5) {
    message = 'Your emissions stayed about the same';
    emoji = '➡️';
  } else if (isImproving) {
    if (percentageChange >= 20) {
      message = `Amazing! You reduced emissions by ${Math.abs(percentageChange)}%`;
      emoji = '🎉';
    } else if (percentageChange >= 10) {
      message = `Great progress! Down ${Math.abs(percentageChange)}% from last period`;
      emoji = '⬇️';
    } else {
      message = `You improved by ${Math.abs(percentageChange)}%`;
      emoji = '👍';
    }
  } else {
    message = `Your emissions increased by ${Math.abs(percentageChange)}% this period`;
    emoji = '⬆️';
  }

  return {
    percentageChange: Math.abs(percentageChange),
    isImproving,
    message,
    emoji,
  };
}

/**
 * AI Recommendations based on patterns
 */
export function getAIRecommendations(
  entries: DailyEntry[],
  profile: UserProfile
): Array<{
  emoji: string;
  action: string;
  savings: number;
  category: 'transport' | 'energy' | 'diet' | 'plastic' | 'habits';
  type: 'carbon' | 'plastic';
}> {
  if (entries.length === 0) return [];

  const summary = calculatePeriodSummary(entries, [], 'week');
  const recommendations = [];

  // Calculate percentages
  const totalCO2 = summary.totalCO2 || 1;
  const transportPct = (summary.breakdown.transportation / totalCO2) * 100;
  const energyPct = (summary.breakdown.energy / totalCO2) * 100;
  const dietPct = (summary.breakdown.food / totalCO2) * 100;

  // Transport patterns
  const carDays = entries.filter(e => e.transportation.mode === 'car').length;
  const avgDistance = entries.reduce((sum, e) => sum + e.transportation.distanceKm, 0) / entries.length;

  if (carDays >= 4 && avgDistance > 15) {
    recommendations.push({
      emoji: '🚌',
      action: 'Try public transport 2 days this week for your commute',
      savings: Math.round(summary.breakdown.transportation * 0.4),
      category: 'transport',
      type: 'carbon',
    });
  } else if (carDays >= 2) {
    recommendations.push({
      emoji: '🚴',
      action: 'Replace short car trips with biking or walking',
      savings: Math.round(summary.breakdown.transportation * 0.25),
      category: 'transport',
      type: 'carbon',
    });
  }

  // Energy patterns
  if (energyPct > 30) {
    recommendations.push({
      emoji: '💡',
      action: 'Turn off lights and unplug devices when not in use',
      savings: Math.round(summary.breakdown.energy * 0.2),
      category: 'energy',
      type: 'carbon',
    });
  }

  // Diet patterns
  const highImpactDays = entries.filter(e => e.diet.impact === 'high').length;
  if (highImpactDays >= 5) {
    recommendations.push({
      emoji: '🌱',
      action: 'Try 2-3 plant-based meals this week',
      savings: Math.round(summary.breakdown.food * 0.3),
      category: 'diet',
      type: 'carbon',
    });
  } else if (highImpactDays >= 3) {
    recommendations.push({
      emoji: '🥗',
      action: 'Reduce meat portions or choose poultry over red meat',
      savings: Math.round(summary.breakdown.food * 0.15),
      category: 'diet',
      type: 'carbon',
    });
  }

  // Plastic patterns
  const avgBottles = entries.reduce((sum, e) => sum + e.plastic.bottles, 0) / entries.length;
  const avgBags = entries.reduce((sum, e) => sum + e.plastic.bags, 0) / entries.length;

  if (avgBottles >= 1.5) {
    recommendations.push({
      emoji: '♻️',
      action: 'Switch to a reusable water bottle',
      savings: Math.round(avgBottles * 30 * 7), // grams per week
      category: 'plastic',
      type: 'plastic',
    });
  }

  if (avgBags >= 1) {
    recommendations.push({
      emoji: '🛍️',
      action: 'Bring reusable bags when shopping',
      savings: Math.round(avgBags * 8 * 7),
      category: 'plastic',
      type: 'plastic',
    });
  }

  // Habit patterns
  const habitsRate = summary.habitsCompleted / (entries.length * 4); // 4 habits per day
  if (habitsRate < 0.5) {
    recommendations.push({
      emoji: '✅',
      action: 'Complete daily habit checklist for easy wins',
      savings: Math.round((1 - habitsRate) * 8), // potential savings
      category: 'habits',
      type: 'carbon',
    });
  }

  // Plastic-free streak
  if (summary.plasticFreeStreak < 3) {
    recommendations.push({
      emoji: '🚫',
      action: 'Build a plastic-free habit streak',
      savings: Math.round(38 * 7), // potential savings
      category: 'plastic',
      type: 'plastic',
    });
  }

  // Sort by savings and return top 5
  return recommendations
    .sort((a, b) => b.savings - a.savings)
    .slice(0, 5);
}
