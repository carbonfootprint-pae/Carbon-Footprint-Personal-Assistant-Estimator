import type { UserProfile } from '../types';

// Emission factors for calculations
const EMISSION_FACTORS = {
  car: {
    electric: 0.05,
    hybrid: 0.12,
    petrol: 0.18,
    diesel: 0.17,
  },
  flight: 90,
  beef: 27,
  dairy: 1.2,
  electricity: 0.5,
};

export interface Recommendation {
  id: string;
  emoji: string;
  action: string;
  savings: number;
  category: 'transport' | 'energy' | 'diet';
}

export interface WeeklyInsight {
  message: string;
  emoji: string;
}

/**
 * Rule-based AI logic to generate top 3 recommendations
 */
export function generateTop3Recommendations(
  profile: UserProfile,
  emissions: { transportation: number; homeEnergy: number; food: number; total: number }
): Recommendation[] {
  const allRecommendations: Recommendation[] = [];

  // Calculate percentages
  const transportPct = (emissions.transportation / emissions.total) * 100;
  const energyPct = (emissions.homeEnergy / emissions.total) * 100;
  const dietPct = (emissions.food / emissions.total) * 100;

  // TRANSPORTATION RULES
  
  // Rule: High car usage (petrol/diesel)
  if (
    (profile.transportation.carType === 'petrol' || profile.transportation.carType === 'diesel') &&
    profile.transportation.monthlyKm > 200
  ) {
    const savingsPerDay = Math.round(
      (profile.transportation.monthlyKm / 30) * 0.3 * EMISSION_FACTORS.car[profile.transportation.carType]
    );
    allRecommendations.push({
      id: 'drive-less',
      emoji: '🚗',
      action: 'Drive 2 days less per week',
      savings: savingsPerDay * 8, // 2 days/week * 4 weeks
      category: 'transport',
    });
  }

  // Rule: Too many flights (> 2/year)
  if (profile.transportation.flightsPerYear > 2) {
    const savingsPerFlight = Math.round(EMISSION_FACTORS.flight);
    allRecommendations.push({
      id: 'reduce-flights',
      emoji: '✈️',
      action: 'Cut 1 flight per year',
      savings: Math.round(savingsPerFlight / 12), // Monthly savings
      category: 'transport',
    });
  }

  // Rule: Low biking/walking despite car ownership
  if (
    profile.transportation.carType !== 'none' &&
    profile.transportation.bikingWalkingDays < 3 &&
    profile.transportation.monthlyKm > 150
  ) {
    const savings = Math.round(profile.transportation.monthlyKm * 0.15 * EMISSION_FACTORS.car[profile.transportation.carType]);
    allRecommendations.push({
      id: 'bike-walk',
      emoji: '🚴',
      action: 'Bike or walk for short trips',
      savings,
      category: 'transport',
    });
  }

  // Rule: Consider electric if high petrol/diesel usage
  if (
    (profile.transportation.carType === 'petrol' || profile.transportation.carType === 'diesel') &&
    profile.transportation.monthlyKm > 400
  ) {
    const currentCarEmissions = profile.transportation.monthlyKm * EMISSION_FACTORS.car[profile.transportation.carType];
    const electricEmissions = profile.transportation.monthlyKm * EMISSION_FACTORS.car.electric;
    const savings = Math.round(currentCarEmissions - electricEmissions);
    allRecommendations.push({
      id: 'ev-switch',
      emoji: '⚡',
      action: 'Switch to electric vehicle',
      savings,
      category: 'transport',
    });
  }

  // ENERGY RULES
  
  // Rule: High electricity usage (> 300 kWh/month)
  if (profile.homeEnergy.monthlyElectricity > 300) {
    const savings = Math.round(profile.homeEnergy.monthlyElectricity * 0.1 * EMISSION_FACTORS.electricity);
    allRecommendations.push({
      id: 'reduce-electricity',
      emoji: '💡',
      action: 'Reduce electricity by 10%',
      savings,
      category: 'energy',
    });
  }

  // Rule: Gas or oil heating
  if (profile.homeEnergy.heatingSource === 'gas' || profile.homeEnergy.heatingSource === 'oil') {
    const savings = Math.round(emissions.homeEnergy * 0.15);
    allRecommendations.push({
      id: 'insulation',
      emoji: '🏠',
      action: 'Improve home insulation',
      savings,
      category: 'energy',
    });
  }

  // Rule: Very high electricity (> 500 kWh)
  if (profile.homeEnergy.monthlyElectricity > 500) {
    const savings = Math.round(profile.homeEnergy.monthlyElectricity * 0.15 * EMISSION_FACTORS.electricity);
    allRecommendations.push({
      id: 'efficient-appliances',
      emoji: '❄️',
      action: 'Use energy-efficient appliances',
      savings,
      category: 'energy',
    });
  }

  // DIET RULES
  
  // Rule: High beef consumption (> 3 meals/week)
  if (profile.diet.beefMealsPerWeek > 3) {
    const savings = Math.round(EMISSION_FACTORS.beef * 4.33); // One meal per week for a month
    allRecommendations.push({
      id: 'reduce-beef',
      emoji: '🥩',
      action: 'Reduce beef by 1 meal per week',
      savings,
      category: 'diet',
    });
  }

  // Rule: High dairy consumption (> 2 servings/day)
  if (profile.diet.dairyServingsPerDay > 2) {
    const savings = Math.round(EMISSION_FACTORS.dairy * 30 * 0.33); // Reduce 1/3 of dairy
    allRecommendations.push({
      id: 'reduce-dairy',
      emoji: '🥛',
      action: 'Try plant-based milk alternatives',
      savings,
      category: 'diet',
    });
  }

  // Rule: Omnivore diet with moderate beef
  if (profile.diet.type === 'omnivore' && profile.diet.beefMealsPerWeek >= 2) {
    const savings = Math.round(EMISSION_FACTORS.beef * 2 * 4.33); // 2 meals per week
    allRecommendations.push({
      id: 'meatless-days',
      emoji: '🌱',
      action: 'Try 2 meatless days per week',
      savings,
      category: 'diet',
    });
  }

  // Rule: High food emissions overall
  if (dietPct > 35) {
    const savings = Math.round(emissions.food * 0.2);
    allRecommendations.push({
      id: 'local-seasonal',
      emoji: '🥗',
      action: 'Choose local & seasonal produce',
      savings,
      category: 'diet',
    });
  }

  // Sort by savings (highest first) and return top 3
  const top3 = allRecommendations
    .sort((a, b) => b.savings - a.savings)
    .slice(0, 3);

  // If we have less than 3, add generic recommendations
  if (top3.length < 3) {
    const genericRecs: Recommendation[] = [
      {
        id: 'unplug-devices',
        emoji: '🔌',
        action: 'Unplug devices when not in use',
        savings: Math.round(emissions.homeEnergy * 0.05),
        category: 'energy',
      },
      {
        id: 'cold-wash',
        emoji: '🧺',
        action: 'Wash clothes in cold water',
        savings: Math.round(emissions.homeEnergy * 0.03),
        category: 'energy',
      },
      {
        id: 'reduce-waste',
        emoji: '♻️',
        action: 'Reduce food waste by 25%',
        savings: Math.round(emissions.food * 0.08),
        category: 'diet',
      },
    ];

    while (top3.length < 3 && genericRecs.length > 0) {
      const rec = genericRecs.shift()!;
      // Only add if not already in the list
      if (!top3.find(r => r.id === rec.id)) {
        top3.push(rec);
      }
    }
  }

  return top3;
}

/**
 * Generate weekly insight message (one sentence)
 */
export function generateWeeklyInsight(
  profile: UserProfile,
  emissions: { transportation: number; homeEnergy: number; food: number; total: number }
): WeeklyInsight {
  // Calculate percentages
  const transportPct = (emissions.transportation / emissions.total) * 100;
  const energyPct = (emissions.homeEnergy / emissions.total) * 100;
  const dietPct = (emissions.food / emissions.total) * 100;

  // Find highest category
  const highest = Math.max(transportPct, energyPct, dietPct);

  // Generate insights based on highest category
  if (highest === transportPct) {
    if (profile.transportation.flightsPerYear > 4) {
      return {
        message: 'Flights are your highest impact activity',
        emoji: '✈️',
      };
    }
    if (transportPct > 50) {
      return {
        message: 'Transportation is your biggest emission source',
        emoji: '🚗',
      };
    }
    return {
      message: 'Reducing car trips could significantly lower your footprint',
      emoji: '🚴',
    };
  }

  if (highest === energyPct) {
    if (profile.homeEnergy.monthlyElectricity > 500) {
      return {
        message: 'Your electricity usage is above average - big savings opportunity',
        emoji: '💡',
      };
    }
    if (energyPct > 40) {
      return {
        message: 'Home energy is your primary emission source',
        emoji: '⚡',
      };
    }
    return {
      message: 'Improving home efficiency could cut emissions by 20%',
      emoji: '🏠',
    };
  }

  // Diet is highest
  if (profile.diet.beefMealsPerWeek > 4) {
    return {
      message: 'Reducing beef consumption could save 100+ kg CO₂ per month',
      emoji: '🥩',
    };
  }
  if (dietPct > 35) {
    return {
      message: 'You can reduce 25% emissions by changing diet habits',
      emoji: '🌱',
    };
  }
  return {
    message: 'Small dietary changes create big environmental wins',
    emoji: '🥗',
  };
}
