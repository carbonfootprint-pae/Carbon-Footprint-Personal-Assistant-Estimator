import { useState } from 'react';
import type { UserProfile, DailyEntry, FlightEntry } from '../types';
import { Car, Home, Utensils, Plane, ShoppingBag, Leaf } from 'lucide-react';
import { 
  calculatePeriodSummary, 
  getTrendComparison,
  getAIRecommendations 
} from '../utils/detailedCalculator';
import { getFlightsForPeriod } from '../utils/storage';

interface ComprehensiveDashboardProps {
  profile: UserProfile;
  dailyEntries: DailyEntry[];
  flights: FlightEntry[];
}

export function ComprehensiveDashboard({ profile, dailyEntries, flights }: ComprehensiveDashboardProps) {
  const [period, setPeriod] = useState<'week' | 'month'>('week');

  // Calculate date ranges
  const today = new Date();
  const currentPeriodDays = period === 'week' ? 7 : 30;

  // Current period
  const currentStartDate = new Date(today);
  currentStartDate.setDate(today.getDate() - currentPeriodDays + 1);
  const currentEntries = dailyEntries.filter(
    e => e.date >= currentStartDate.toISOString().split('T')[0]
  );
  const currentFlights = flights.filter(
    f => f.date >= currentStartDate.toISOString().split('T')[0]
  );

  // Previous period
  const previousStartDate = new Date(currentStartDate);
  previousStartDate.setDate(currentStartDate.getDate() - currentPeriodDays);
  const previousEndDate = new Date(currentStartDate);
  previousEndDate.setDate(currentStartDate.getDate() - 1);
  const previousEntries = dailyEntries.filter(
    e => e.date >= previousStartDate.toISOString().split('T')[0] && 
         e.date <= previousEndDate.toISOString().split('T')[0]
  );
  const previousFlights = flights.filter(
    f => f.date >= previousStartDate.toISOString().split('T')[0] && 
         f.date <= previousEndDate.toISOString().split('T')[0]
  );

  // Calculate summaries
  const currentSummary = calculatePeriodSummary(currentEntries, currentFlights, period);
  const previousSummary = calculatePeriodSummary(previousEntries, previousFlights, period);

  // Get trend
  const trend = getTrendComparison(currentSummary, previousSummary);

  // Get recommendations
  const recommendations = getAIRecommendations(currentEntries, profile);

  // Calculate percentages
  const total = currentSummary.totalCO2 || 1;
  const transportPct = Math.round((currentSummary.breakdown.transportation / total) * 100);
  const energyPct = Math.round((currentSummary.breakdown.energy / total) * 100);
  const dietPct = Math.round((currentSummary.breakdown.food / total) * 100);
  const flightPct = Math.round((currentSummary.breakdown.flights / total) * 100);

  const hasData = currentSummary.daysLogged > 0;

  return (
    <div className="space-y-6">
      {/* Period Toggle */}
      <div className="flex items-center justify-between flex-wrap gap-4">
        <div>
          <h2 className="text-[#1B5E20]">Dashboard</h2>
          <p className="text-[#424242]">Your carbon & plastic overview</p>
        </div>
        <div className="flex gap-2 bg-white/80 backdrop-blur-sm p-1 rounded-2xl shadow-md">
          <button
            onClick={() => setPeriod('week')}
            className={`px-4 py-2 rounded-xl transition-all ${
              period === 'week'
                ? 'bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white shadow-md'
                : 'text-[#424242] hover:bg-gray-50'
            }`}
          >
            Week
          </button>
          <button
            onClick={() => setPeriod('month')}
            className={`px-4 py-2 rounded-xl transition-all ${
              period === 'month'
                ? 'bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white shadow-md'
                : 'text-[#424242] hover:bg-gray-50'
            }`}
          >
            Month
          </button>
        </div>
      </div>

      {!hasData ? (
        <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-12 text-center shadow-lg">
          <div className="text-6xl mb-4">📊</div>
          <h3 className="text-2xl text-[#1B5E20] mb-2">No data yet</h3>
          <p className="text-[#424242]">
            Start logging your daily activities to see your environmental impact
          </p>
        </div>
      ) : (
        <>
          {/* Trend Banner */}
          {previousSummary.daysLogged > 0 && (
            <div className={`rounded-3xl p-6 shadow-lg hover-lift border-2 ${
              trend.isImproving 
                ? 'bg-gradient-to-r from-[#E8F5E9] to-[#F1F8E9] border-[#A8E063]' 
                : 'bg-gradient-to-r from-[#FFF9C4] to-[#F9E79F] border-[#F57C00]'
            }`}>
              <div className="flex items-center gap-3">
                <div className="text-4xl">{trend.emoji}</div>
                <div className="flex-1">
                  <p className="text-sm text-[#1B5E20] opacity-75 uppercase tracking-wide">
                    {period === 'week' ? 'This Week' : 'This Month'}
                  </p>
                  <p className="text-lg text-[#1B5E20] mt-1">{trend.message}</p>
                </div>
              </div>
            </div>
          )}

          {/* Hero Stats - CO2 and Plastic */}
          <div className="grid md:grid-cols-2 gap-6">
            {/* CO2 */}
            <div className="bg-gradient-to-br from-[#A8E063] to-[#56AB2F] rounded-3xl p-8 text-white shadow-xl hover-lift">
              <div className="text-center">
                <p className="text-sm opacity-75 uppercase tracking-wide">
                  Carbon Footprint
                </p>
                <div className="text-6xl mt-4 mb-2 animate-scale-in">
                  {currentSummary.totalCO2}
                </div>
                <p className="text-xl opacity-90">kg CO₂</p>
                
                <div className="mt-4 flex justify-center gap-6 text-sm">
                  <div>
                    <div className="text-2xl">{currentSummary.averagePerDay}</div>
                    <p className="text-xs opacity-75">kg per day</p>
                  </div>
                  <div>
                    <div className="text-2xl">{currentSummary.daysLogged}</div>
                    <p className="text-xs opacity-75">days logged</p>
                  </div>
                </div>
              </div>
            </div>

            {/* Plastic */}
            <div className="bg-gradient-to-br from-[#FF7043] to-[#F4511E] rounded-3xl p-8 text-white shadow-xl hover-lift">
              <div className="text-center">
                <p className="text-sm opacity-75 uppercase tracking-wide">
                  Plastic Usage
                </p>
                <div className="text-6xl mt-4 mb-2 animate-scale-in">
                  {currentSummary.totalPlastic}
                </div>
                <p className="text-xl opacity-90">grams</p>
                
                <div className="mt-4 bg-white/20 rounded-2xl p-3">
                  <p className="text-sm opacity-90">Plastic Avoided</p>
                  <p className="text-2xl">🎉 {currentSummary.totalPlasticAvoided}g</p>
                </div>
              </div>
            </div>
          </div>

          {/* Category Breakdown */}
          <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-8 shadow-lg hover-lift">
            <h2 className="mb-6 text-[#1B5E20] flex items-center gap-2">
              <span>📊</span> Carbon Breakdown
            </h2>
            
            <div className="grid sm:grid-cols-2 lg:grid-cols-4 gap-4">
              {/* Transport */}
              <div className="bg-[#E1F5FE] rounded-2xl p-6 text-center hover-lift transition-smooth border-2 border-[#4FC3F7]">
                <div className="w-12 h-12 mx-auto bg-[#4FC3F7] rounded-full flex items-center justify-center shadow-md mb-3">
                  <Car className="w-6 h-6 text-white" />
                </div>
                <p className="text-xs text-[#424242] mb-1">Transport</p>
                <p className="text-3xl text-[#1B5E20] mb-1">{transportPct}%</p>
                <p className="text-xs text-[#424242]">{currentSummary.breakdown.transportation} kg</p>
              </div>

              {/* Energy */}
              <div className="bg-[#FFF3E0] rounded-2xl p-6 text-center hover-lift transition-smooth border-2 border-[#FFB74D]">
                <div className="w-12 h-12 mx-auto bg-[#FFB74D] rounded-full flex items-center justify-center shadow-md mb-3">
                  <Home className="w-6 h-6 text-white" />
                </div>
                <p className="text-xs text-[#424242] mb-1">Energy</p>
                <p className="text-3xl text-[#1B5E20] mb-1">{energyPct}%</p>
                <p className="text-xs text-[#424242]">{currentSummary.breakdown.energy} kg</p>
              </div>

              {/* Diet */}
              <div className="bg-[#E8F5E9] rounded-2xl p-6 text-center hover-lift transition-smooth border-2 border-[#A8E063]">
                <div className="w-12 h-12 mx-auto bg-[#A8E063] rounded-full flex items-center justify-center shadow-md mb-3">
                  <Utensils className="w-6 h-6 text-white" />
                </div>
                <p className="text-xs text-[#424242] mb-1">Diet</p>
                <p className="text-3xl text-[#1B5E20] mb-1">{dietPct}%</p>
                <p className="text-xs text-[#424242]">{currentSummary.breakdown.food} kg</p>
              </div>

              {/* Flights */}
              <div className="bg-[#E3F2FD] rounded-2xl p-6 text-center hover-lift transition-smooth border-2 border-[#42A5F5]">
                <div className="w-12 h-12 mx-auto bg-[#42A5F5] rounded-full flex items-center justify-center shadow-md mb-3">
                  <Plane className="w-6 h-6 text-white" />
                </div>
                <p className="text-xs text-[#424242] mb-1">Flights</p>
                <p className="text-3xl text-[#1B5E20] mb-1">{flightPct}%</p>
                <p className="text-xs text-[#424242]">{currentSummary.breakdown.flights} kg</p>
              </div>
            </div>
          </div>

          {/* Habits & Plastic Stats */}
          <div className="grid md:grid-cols-2 gap-6">
            {/* Habits */}
            <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
              <h3 className="text-lg text-[#1B5E20] mb-4 flex items-center gap-2">
                ✅ Habits Completed
              </h3>
              <div className="text-center">
                <div className="text-5xl text-[#66BB6A] mb-2">{currentSummary.habitsCompleted}</div>
                <p className="text-sm text-[#424242]">eco-friendly actions this {period}</p>
              </div>
            </div>

            {/* Plastic-Free Streak */}
            <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-6 shadow-lg hover-lift">
              <h3 className="text-lg text-[#1B5E20] mb-4 flex items-center gap-2">
                🔥 Plastic-Free Streak
              </h3>
              <div className="text-center">
                <div className="text-5xl text-[#26A69A] mb-2">{currentSummary.plasticFreeStreak}</div>
                <p className="text-sm text-[#424242]">consecutive days</p>
              </div>
            </div>
          </div>

          {/* AI Recommendations */}
          {recommendations.length > 0 && (
            <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-8 shadow-lg hover-lift">
              <h2 className="mb-6 text-[#1B5E20] flex items-center gap-2">
                🤖 AI Recommendations
              </h2>
              
              <div className="space-y-4">
                {recommendations.map((rec, index) => (
                  <div
                    key={index}
                    className={`p-6 rounded-2xl shadow-md hover-lift transition-smooth border-2 ${
                      rec.type === 'carbon'
                        ? rec.category === 'transport'
                          ? 'bg-[#E1F5FE] border-[#4FC3F7]'
                          : rec.category === 'energy'
                          ? 'bg-[#FFF3E0] border-[#FFB74D]'
                          : rec.category === 'diet'
                          ? 'bg-[#E8F5E9] border-[#A8E063]'
                          : 'bg-[#F3E5F5] border-[#AB47BC]'
                        : 'bg-[#FFE0B2] border-[#FF7043]'
                    }`}
                  >
                    <div className="flex items-center justify-between gap-4 flex-wrap">
                      <div className="flex items-center gap-4 flex-1">
                        <div className="text-4xl">{rec.emoji}</div>
                        <div className="flex-1 min-w-[200px]">
                          <p className="text-lg text-[#1B5E20]">{rec.action}</p>
                          <p className="text-xs text-[#424242] mt-1 uppercase tracking-wide">
                            {rec.type === 'carbon' ? '🌍 Carbon' : '♻️ Plastic'} · {rec.category}
                          </p>
                        </div>
                      </div>
                      <div className="text-right">
                        <div className={`px-4 py-2 rounded-full shadow-md text-white ${
                          rec.type === 'carbon'
                            ? 'bg-gradient-to-r from-[#A8E063] to-[#56AB2F]'
                            : 'bg-gradient-to-r from-[#FF7043] to-[#F4511E]'
                        }`}>
                          <p className="text-xl">−{rec.savings}</p>
                          <p className="text-xs opacity-90">{rec.type === 'carbon' ? 'kg CO₂' : 'g plastic'}</p>
                        </div>
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}
        </>
      )}
    </div>
  );
}
