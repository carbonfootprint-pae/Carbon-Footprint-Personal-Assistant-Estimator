import type { UserProfile, EmissionRecord, Badge, DailyEntry, FlightEntry } from '../types';

const STORAGE_KEYS = {
  PROFILE: 'carbon_tracker_profile',
  EMISSIONS: 'carbon_tracker_emissions',
  BADGES: 'carbon_tracker_badges',
  DAILY_ENTRIES: 'carbon_tracker_daily_entries',
  FLIGHTS: 'carbon_tracker_flights',
};

export function saveProfile(profile: UserProfile): void {
  localStorage.setItem(STORAGE_KEYS.PROFILE, JSON.stringify(profile));
}

export function getProfile(): UserProfile | null {
  const data = localStorage.getItem(STORAGE_KEYS.PROFILE);
  return data ? JSON.parse(data) : null;
}

// Daily Entry functions
export function saveDailyEntry(entry: DailyEntry): void {
  const entries = getDailyEntries();
  const existingIndex = entries.findIndex(e => e.date === entry.date && e.userId === entry.userId);
  
  if (existingIndex >= 0) {
    entries[existingIndex] = entry;
  } else {
    entries.push(entry);
  }
  
  // Sort by date (newest first)
  entries.sort((a, b) => b.date.localeCompare(a.date));
  
  localStorage.setItem(STORAGE_KEYS.DAILY_ENTRIES, JSON.stringify(entries));
}

export function getDailyEntries(userId?: string): DailyEntry[] {
  const data = localStorage.getItem(STORAGE_KEYS.DAILY_ENTRIES);
  const allEntries: DailyEntry[] = data ? JSON.parse(data) : [];
  
  if (userId) {
    return allEntries.filter(e => e.userId === userId);
  }
  
  return allEntries;
}

export function getDailyEntry(userId: string, date: string): DailyEntry | null {
  const entries = getDailyEntries(userId);
  return entries.find(e => e.date === date) || null;
}

export function getEntriesForPeriod(
  userId: string, 
  startDate: string, 
  endDate: string
): DailyEntry[] {
  const entries = getDailyEntries(userId);
  return entries.filter(e => e.date >= startDate && e.date <= endDate);
}

// Legacy emission record functions (kept for backward compatibility)
export function saveEmissionRecord(record: EmissionRecord): void {
  const records = getEmissionRecords();
  const existingIndex = records.findIndex(r => r.month === record.month);
  
  if (existingIndex >= 0) {
    records[existingIndex] = record;
  } else {
    records.push(record);
  }
  
  localStorage.setItem(STORAGE_KEYS.EMISSIONS, JSON.stringify(records));
}

export function getEmissionRecords(): EmissionRecord[] {
  const data = localStorage.getItem(STORAGE_KEYS.EMISSIONS);
  return data ? JSON.parse(data) : [];
}

export function saveBadges(badges: Badge[]): void {
  localStorage.setItem(STORAGE_KEYS.BADGES, JSON.stringify(badges));
}

export function getBadges(): Badge[] {
  const data = localStorage.getItem(STORAGE_KEYS.BADGES);
  if (!data) {
    return getInitialBadges();
  }
  return JSON.parse(data);
}

function getInitialBadges(): Badge[] {
  return [
    {
      id: '1',
      name: 'First Steps',
      description: 'Complete your profile',
      icon: '🌱',
      earned: false,
    },
    {
      id: '2',
      name: 'Week Streak',
      description: 'Log 7 days in a row',
      icon: '🔥',
      earned: false,
    },
    {
      id: '3',
      name: 'Eco Warrior',
      description: 'Reduce emissions by 10%',
      icon: '🌍',
      earned: false,
    },
    {
      id: '4',
      name: 'Climate Champion',
      description: 'Reduce emissions by 25%',
      icon: '🏆',
      earned: false,
    },
    {
      id: '5',
      name: 'Low Carbon Day',
      description: 'Achieve below 10kg CO₂ in a day',
      icon: '👑',
      earned: false,
    },
  ];
}

export function checkAndUpdateBadges(profile: UserProfile, dailyEntries: DailyEntry[]): Badge[] {
  const badges = getBadges();
  
  // First Steps - complete profile
  if (profile && !badges[0].earned) {
    badges[0].earned = true;
    badges[0].earnedDate = new Date().toISOString();
  }
  
  // Week Streak - 7 consecutive days
  if (dailyEntries.length >= 7 && !badges[1].earned) {
    const sorted = [...dailyEntries].sort((a, b) => b.date.localeCompare(a.date));
    let streak = 1;
    for (let i = 0; i < sorted.length - 1; i++) {
      const current = new Date(sorted[i].date);
      const next = new Date(sorted[i + 1].date);
      const diffDays = Math.floor((current.getTime() - next.getTime()) / (1000 * 60 * 60 * 24));
      if (diffDays === 1) {
        streak++;
        if (streak >= 7) {
          badges[1].earned = true;
          badges[1].earnedDate = new Date().toISOString();
          break;
        }
      } else {
        break;
      }
    }
  }
  
  // Eco Warrior - 10% reduction (compare week-over-week)
  if (dailyEntries.length >= 14 && !badges[2].earned) {
    const sorted = [...dailyEntries].sort((a, b) => b.date.localeCompare(a.date));
    const lastWeek = sorted.slice(0, 7);
    const prevWeek = sorted.slice(7, 14);
    
    const lastWeekAvg = lastWeek.reduce((sum, e) => sum + e.calculatedCO2.total, 0) / lastWeek.length;
    const prevWeekAvg = prevWeek.reduce((sum, e) => sum + e.calculatedCO2.total, 0) / prevWeek.length;
    
    const reduction = ((prevWeekAvg - lastWeekAvg) / prevWeekAvg) * 100;
    
    if (reduction >= 10) {
      badges[2].earned = true;
      badges[2].earnedDate = new Date().toISOString();
    }
    
    if (reduction >= 25 && !badges[3].earned) {
      badges[3].earned = true;
      badges[3].earnedDate = new Date().toISOString();
    }
  }
  
  // Low Carbon Day
  if (dailyEntries.length > 0 && !badges[4].earned) {
    const hasLowDay = dailyEntries.some(e => e.calculatedCO2.total < 10);
    if (hasLowDay) {
      badges[4].earned = true;
      badges[4].earnedDate = new Date().toISOString();
    }
  }
  
  saveBadges(badges);
  return badges;
}

// Flight Entry functions
export function saveFlightEntry(entry: FlightEntry): void {
  const flights = getFlightEntries();
  flights.push(entry);
  flights.sort((a, b) => b.date.localeCompare(a.date));
  localStorage.setItem(STORAGE_KEYS.FLIGHTS, JSON.stringify(flights));
}

export function getFlightEntries(userId?: string): FlightEntry[] {
  const data = localStorage.getItem(STORAGE_KEYS.FLIGHTS);
  const allFlights: FlightEntry[] = data ? JSON.parse(data) : [];
  
  if (userId) {
    return allFlights.filter(f => f.userId === userId);
  }
  
  return allFlights;
}

export function getFlightsForPeriod(
  userId: string,
  startDate: string,
  endDate: string
): FlightEntry[] {
  const flights = getFlightEntries(userId);
  return flights.filter(f => f.date >= startDate && f.date <= endDate);
}