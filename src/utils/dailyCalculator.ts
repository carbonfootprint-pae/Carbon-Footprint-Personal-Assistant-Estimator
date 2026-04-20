import type { UserProfile, DailyEntry } from '../types';

/**
 * Daily CO2 Calculator for simplified inputs
 * Maps None/Low/High inputs to CO2 estimates
 */

// Daily emission estimates (kg CO2 per day)
const DAILY_EMISSION_FACTORS = {
  transportation: {
    none: 0, // Walking/biking only
    low: 3, // Some public transit or short car trips
    high: 12, // Significant driving or long commutes
  },
  energy: {
    low: 5, // Energy-conscious usage
    normal: 10, // Average household usage
    high: 18, // High usage (AC, heating, many devices)
  },
  diet: {
    veg: 4, // Vegetarian/vegan
    mixed: 7, // Balanced diet with some meat
    'meat-heavy': 12, // High meat consumption
  },
};

/**
 * Calculate daily CO2 based on simplified inputs
 */
export function calculateDailyCO2(
  transportation: 'none' | 'low' | 'high',
  energy: 'low' | 'normal' | 'high',
  diet: 'veg' | 'mixed' | 'meat-heavy',
  householdSize: number = 1
): { transportation: number; energy: number; food: number; total: number } {
  const transportCO2 = DAILY_EMISSION_FACTORS.transportation[transportation];
  const energyCO2 = DAILY_EMISSION_FACTORS.energy[energy] / householdSize;
  const foodCO2 = DAILY_EMISSION_FACTORS.diet[diet];

  return {
    transportation: Math.round(transportCO2),
    energy: Math.round(energyCO2),
    food: Math.round(foodCO2),
    total: Math.round(transportCO2 + energyCO2 + foodCO2),
  };
}

/**
 * Calculate weekly summary from daily entries
 */
export function calculateWeeklySummary(entries: DailyEntry[]) {
  if (entries.length === 0) {
    return {
      totalCO2: 0,
      breakdown: { transportation: 0, energy: 0, food: 0 },
      averagePerDay: 0,
      daysLogged: 0,
    };
  }

  const totals = entries.reduce(
    (acc, entry) => ({
      transportation: acc.transportation + entry.calculatedCO2.transportation,
      energy: acc.energy + entry.calculatedCO2.energy,
      food: acc.food + entry.calculatedCO2.food,
      total: acc.total + entry.calculatedCO2.total,
    }),
    { transportation: 0, energy: 0, food: 0, total: 0 }
  );

  return {
    totalCO2: totals.total,
    breakdown: {
      transportation: totals.transportation,
      energy: totals.energy,
      food: totals.food,
    },
    averagePerDay: Math.round(totals.total / entries.length),
    daysLogged: entries.length,
  };
}

/**
 * Calculate monthly summary from daily entries
 */
export function calculateMonthlySummary(entries: DailyEntry[]) {
  return calculateWeeklySummary(entries); // Same calculation, different time period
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

  // Compare averages per day for fair comparison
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
 * Get AI recommendations based on daily patterns
 */
export function getDailyRecommendations(
  recentEntries: DailyEntry[],
  profile: UserProfile
): Array<{ emoji: string; action: string; savings: number; category: string }> {
  if (recentEntries.length === 0) return [];

  const summary = calculateWeeklySummary(recentEntries);
  const total = summary.totalCO2;

  // Calculate percentages
  const transportPct = (summary.breakdown.transportation / total) * 100;
  const energyPct = (summary.breakdown.energy / total) * 100;
  const dietPct = (summary.breakdown.food / total) * 100;

  const recommendations = [];

  // Find highest category
  const highest = Math.max(transportPct, energyPct, dietPct);

  // Transportation recommendations
  if (highest === transportPct && transportPct > 35) {
    recommendations.push({
      emoji: '🚴',
      action: 'Use public transport or bike 2 days this week',
      savings: Math.round(summary.breakdown.transportation * 0.3),
      category: 'transport',
    });
  } else if (transportPct > 25) {
    recommendations.push({
      emoji: '🚗',
      action: 'Combine errands into one trip',
      savings: Math.round(summary.breakdown.transportation * 0.15),
      category: 'transport',
    });
  }

  // Energy recommendations
  if (highest === energyPct && energyPct > 35) {
    recommendations.push({
      emoji: '💡',
      action: 'Reduce electricity usage by 20%',
      savings: Math.round(summary.breakdown.energy * 0.2),
      category: 'energy',
    });
  } else if (energyPct > 25) {
    recommendations.push({
      emoji: '🔌',
      action: 'Unplug devices when not in use',
      savings: Math.round(summary.breakdown.energy * 0.1),
      category: 'energy',
    });
  }

  // Diet recommendations
  if (highest === dietPct && dietPct > 35) {
    recommendations.push({
      emoji: '🌱',
      action: 'Try 2 vegetarian days this week',
      savings: Math.round(summary.breakdown.food * 0.25),
      category: 'diet',
    });
  } else if (dietPct > 25) {
    recommendations.push({
      emoji: '🥗',
      action: 'Reduce meat portions by half',
      savings: Math.round(summary.breakdown.food * 0.15),
      category: 'diet',
    });
  }

  // Add generic recommendations if needed
  if (recommendations.length < 3) {
    const generic = [
      {
        emoji: '🚲',
        action: 'Walk or bike for short trips',
        savings: Math.round(summary.breakdown.transportation * 0.2),
        category: 'transport',
      },
      {
        emoji: '🌡️',
        action: 'Lower thermostat by 1°C',
        savings: Math.round(summary.breakdown.energy * 0.12),
        category: 'energy',
      },
      {
        emoji: '♻️',
        action: 'Reduce food waste',
        savings: Math.round(summary.breakdown.food * 0.1),
        category: 'diet',
      },
    ];

    recommendations.push(...generic.slice(0, 3 - recommendations.length));
  }

  return recommendations.slice(0, 3);
}
