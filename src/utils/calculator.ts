import type { UserProfile } from '../types';

// Emission factors (kg CO2)
const EMISSION_FACTORS = {
  transportation: {
    car: {
      electric: 0.05,  // kg CO2 per km
      hybrid: 0.12,
      petrol: 0.18,
      diesel: 0.17,
      none: 0,
    },
    publicTransit: 0.089, // kg CO2 per hour
    flight: 90, // kg CO2 per flight (average short-haul)
  },
  energy: {
    electricity: 0.5, // kg CO2 per kWh (global average)
    gas: 0.185, // kg CO2 per kWh
    oil: 0.265, // kg CO2 per kWh
    renewable: 0.01, // minimal emissions
  },
  diet: {
    omnivore: 208, // kg CO2 per month
    pescatarian: 150,
    vegetarian: 125,
    vegan: 100,
    beef: 27, // kg CO2 per meal
    dairy: 1.2, // kg CO2 per serving
  },
};

export function calculateMonthlyEmissions(profile: UserProfile) {
  // Transportation emissions
  const carEmissions = profile.transportation.carType !== 'none'
    ? profile.transportation.monthlyKm * EMISSION_FACTORS.transportation.car[profile.transportation.carType]
    : 0;
  
  const publicTransitEmissions = profile.transportation.publicTransitHours * EMISSION_FACTORS.transportation.publicTransit;
  
  const flightEmissions = (profile.transportation.flightsPerYear * EMISSION_FACTORS.transportation.flight) / 12;
  
  const totalTransportation = carEmissions + publicTransitEmissions + flightEmissions;

  // Home energy emissions
  const electricityEmissions = profile.homeEnergy.monthlyElectricity * EMISSION_FACTORS.energy.electricity;
  
  const heatingEmissions = profile.homeEnergy.heatingSource === 'gas'
    ? 100 * EMISSION_FACTORS.energy.gas
    : profile.homeEnergy.heatingSource === 'oil'
    ? 80 * EMISSION_FACTORS.energy.oil
    : profile.homeEnergy.heatingSource === 'renewable'
    ? 50 * EMISSION_FACTORS.energy.renewable
    : 60 * EMISSION_FACTORS.energy.electricity;
  
  const totalEnergy = (electricityEmissions + heatingEmissions) / profile.householdSize;

  // Food emissions
  const baseDietEmissions = EMISSION_FACTORS.diet[profile.diet.type];
  const beefEmissions = profile.diet.beefMealsPerWeek * EMISSION_FACTORS.diet.beef * 4.33; // weeks per month
  const dairyEmissions = profile.diet.dairyServingsPerDay * EMISSION_FACTORS.diet.dairy * 30;
  
  const totalFood = baseDietEmissions + beefEmissions + dairyEmissions;

  return {
    transportation: Math.round(totalTransportation),
    homeEnergy: Math.round(totalEnergy),
    food: Math.round(totalFood),
    total: Math.round(totalTransportation + totalEnergy + totalFood),
  };
}

export function calculateYearlyEmissions(profile: UserProfile) {
  const monthly = calculateMonthlyEmissions(profile);
  return {
    transportation: monthly.transportation * 12,
    homeEnergy: monthly.homeEnergy * 12,
    food: monthly.food * 12,
    total: monthly.total * 12,
  };
}

export function generatePersonalizedTips(profile: UserProfile, emissions: ReturnType<typeof calculateMonthlyEmissions>) {
  const tips = [];

  // Transportation tips
  if (profile.transportation.carType === 'petrol' || profile.transportation.carType === 'diesel') {
    tips.push({
      category: 'transportation' as const,
      title: 'Consider an Electric or Hybrid Vehicle',
      description: 'Switching to an electric vehicle could reduce your transport emissions by up to 70%.',
      potentialSavings: Math.round(emissions.transportation * 0.7),
    });
  }

  if (profile.transportation.monthlyKm > 200 && profile.transportation.bikingWalkingDays < 5) {
    const carType = profile.transportation.carType;
    if (carType !== 'none') {
      tips.push({
        category: 'transportation' as const,
        title: 'Bike or Walk for Short Trips',
        description: 'Replacing one car trip per week with biking could save significant emissions.',
        potentialSavings: Math.round(profile.transportation.monthlyKm * 0.15 * EMISSION_FACTORS.transportation.car[carType]),
      });
    }
  }

  if (profile.transportation.flightsPerYear > 2) {
    tips.push({
      category: 'transportation' as const,
      title: 'Reduce Air Travel',
      description: 'Consider video calls for business or train travel for shorter distances.',
      potentialSavings: Math.round(EMISSION_FACTORS.transportation.flight * (profile.transportation.flightsPerYear - 2) / 12),
    });
  }

  // Energy tips
  if (profile.homeEnergy.monthlyElectricity > 300) {
    tips.push({
      category: 'energy' as const,
      title: 'Reduce Energy Consumption',
      description: 'LED bulbs, efficient appliances, and turning off devices can cut energy use by 20%.',
      potentialSavings: Math.round(emissions.homeEnergy * 0.2),
    });
  }

  if (profile.homeEnergy.heatingSource === 'gas' || profile.homeEnergy.heatingSource === 'oil') {
    tips.push({
      category: 'energy' as const,
      title: 'Improve Home Insulation',
      description: 'Better insulation and lowering your thermostat by 1°C can reduce heating emissions by 10-15%.',
      potentialSavings: Math.round(emissions.homeEnergy * 0.125),
    });
  }

  // Diet tips
  if (profile.diet.beefMealsPerWeek > 3) {
    tips.push({
      category: 'food' as const,
      title: 'Reduce Beef Consumption',
      description: 'Replacing one beef meal per week with chicken or plant-based alternatives saves substantial CO₂.',
      potentialSavings: Math.round(EMISSION_FACTORS.diet.beef * 4.33),
    });
  }

  if (profile.diet.type === 'omnivore' && profile.diet.dairyServingsPerDay > 2) {
    tips.push({
      category: 'food' as const,
      title: 'Try Plant-Based Alternatives',
      description: 'Replacing some dairy with plant-based options can reduce food emissions.',
      potentialSavings: Math.round(EMISSION_FACTORS.diet.dairy * 30 * 0.5),
    });
  }

  // Return top 5 tips sorted by potential savings
  return tips.sort((a, b) => b.potentialSavings - a.potentialSavings).slice(0, 5);
}

export function calculateProgress(currentEmissions: number, previousEmissions: number) {
  if (!previousEmissions) return 0;
  const reduction = ((previousEmissions - currentEmissions) / previousEmissions) * 100;
  return Math.round(reduction);
}