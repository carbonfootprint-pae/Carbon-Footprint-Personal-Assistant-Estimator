export interface UserProfile {
  id: string;
  name: string;
  householdSize: number;
  // Optional monthly energy data
  monthlyEnergy?: {
    electricityKwh: number;
    gasKwh?: number;
    lastUpdated: string; // YYYY-MM format
  };
  createdAt: string;
}

// Daily log entry with detailed inputs
export interface DailyEntry {
  id: string;
  userId: string;
  date: string; // YYYY-MM-DD format

  // Transport (detailed)
  transportation: {
    mode: "car" | "bus" | "train" | "bike" | "walk" | "none";
    distanceKm: number;
  };

  // Diet
  diet: {
    impact: "low" | "medium" | "high"; // plant-based, vegetarian/poultry, meat-heavy
    servings?: number; // optional
  };

  // Daily habits (yes/no)
  habits: {
    turnedOffLights: boolean;
    usedReusableItems: boolean;
    shorterShower: boolean;
    airDriedClothes: boolean;
  };

  // Single-use plastic tracking
  plastic: {
    bottles: number;
    packaging: number;
    bags: number;
  };

  // Plastic-free goals
  plasticFreeGoals: {
    refusedStraw: boolean;
    usedOwnBag: boolean;
    choseNonPlastic: boolean;
  };

  // Calculated values
  calculatedCO2: {
    transportation: number;
    energy: number; // based on monthly average
    food: number;
    total: number;
  };

  calculatedPlastic: {
    total: number; // grams
    avoided: number; // grams avoided through plastic-free goals
  };

  createdAt: string;
}

// Flight entry (occasional)
export interface FlightEntry {
  id: string;
  userId: string;
  date: string;
  tripType: "one-way" | "round-trip";
  durationHours: number;
  calculatedCO2: number;
  createdAt: string;
}

// Weekly/Monthly summary
export interface PeriodSummary {
  period: "week" | "month";
  startDate: string;
  endDate: string;
  totalCO2: number;
  breakdown: {
    transportation: number;
    energy: number;
    food: number;
    flights: number;
  };
  totalPlastic: number; // grams
  totalPlasticAvoided: number; // grams
  averagePerDay: number;
  daysLogged: number;
  habitsCompleted: number; // total habit checks
  plasticFreeStreak: number; // consecutive days with plastic-free goals
}

export interface EmissionRecord {
  id: string;
  userId: string;
  month: string; // YYYY-MM format
  transportation: number;
  homeEnergy: number;
  food: number;
  total: number;
  createdAt: string;
}

export interface Badge {
  id: string;
  name: string;
  description: string;
  icon: string;
  earned: boolean;
  earnedDate?: string;
}

export interface Tip {
  id: string;
  category: "transportation" | "energy" | "food";
  title: string;
  description: string;
  potentialSavings: number; // kg CO2
}