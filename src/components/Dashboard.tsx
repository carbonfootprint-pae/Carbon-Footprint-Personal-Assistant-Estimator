import { useState } from 'react';
import type { UserProfile, DailyEntry } from '../types';
import { Car, Home, Utensils, TrendingDown, TrendingUp, Calendar } from 'lucide-react';
import { 
  calculateWeeklySummary, 
  calculateMonthlySummary, 
  getTrendComparison,
  getDailyRecommendations 
} from '../utils/dailyCalculator';
import { getEntriesForPeriod } from '../utils/storage';

interface DashboardProps {
  profile: UserProfile;
  dailyEntries: DailyEntry[];
}

export function Dashboard({ profile, dailyEntries }: DashboardProps) {
  const [period, setPeriod] = useState<'week' | 'month'>('week');

  // Calculate date ranges
  const today = new Date();
  const currentPeriodDays = period === 'week' ? 7 : 30;
  const previousPeriodDays = period === 'week' ? 7 : 30;

  // Current period
  const currentStartDate = new Date(today);
  currentStartDate.setDate(today.getDate() - currentPeriodDays + 1);
  const currentEntries = dailyEntries.filter(
    e => e.date >= currentStartDate.toISOString().split('T')[0]
  );

  // Previous period
  const previousStartDate = new Date(currentStartDate);
  previousStartDate.setDate(currentStartDate.getDate() - previousPeriodDays);
  const previousEndDate = new Date(currentStartDate);
  previousEndDate.setDate(currentStartDate.getDate() - 1);
  const previousEntries = dailyEntries.filter(
    e => e.date >= previousStartDate.toISOString().split('T')[0] && 
         e.date <= previousEndDate.toISOString().split('T')[0]
  );

  // Calculate summaries
  const currentSummary = period === 'week' 
    ? calculateWeeklySummary(currentEntries)
    : calculateMonthlySummary(currentEntries);
  
  const previousSummary = period === 'week'
    ? calculateWeeklySummary(previousEntries)
    : calculateMonthlySummary(previousEntries);

  // Get trend
  const trend = getTrendComparison(currentSummary, previousSummary);

  // Get recommendations
  const recommendations = getDailyRecommendations(currentEntries, profile);

  // Calculate percentages
  const total = currentSummary.totalCO2 || 1; // Avoid division by zero
  const transportPct = Math.round((currentSummary.breakdown.transportation / total) * 100);
  const energyPct = Math.round((currentSummary.breakdown.energy / total) * 100);
  const dietPct = Math.round((currentSummary.breakdown.food / total) * 100);

  const hasData = currentSummary.daysLogged > 0;

  return (
    <div className="space-y-6">
      {/* Period Toggle */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-[#1B5E20]">Dashboard</h2>
          <p className="text-[#424242]">Your carbon footprint overview</p>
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
            Start logging your daily activities to see your carbon footprint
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

          {/* Total Carbon - Hero Section */}
          <div className="bg-gradient-to-br from-[#A8E063] to-[#56AB2F] rounded-3xl p-8 text-white shadow-xl hover-lift">
            <div className="text-center">
              <p className="text-sm opacity-75 uppercase tracking-wide">
                Total Carbon ({period === 'week' ? 'Last 7 Days' : 'Last 30 Days'})
              </p>
              <div className="text-7xl mt-4 mb-2 animate-scale-in">
                {currentSummary.totalCO2}
              </div>
              <p className="text-2xl opacity-90">kg CO₂</p>
              
              <div className="mt-6 flex justify-center gap-8 text-lg">
                <div>
                  <div className="text-3xl">{currentSummary.averagePerDay}</div>
                  <p className="text-sm opacity-75">kg per day</p>
                </div>
                <div>
                  <div className="text-3xl">{currentSummary.daysLogged}</div>
                  <p className="text-sm opacity-75">days logged</p>
                </div>
              </div>
            </div>
          </div>

          {/* Category Breakdown */}
          <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-8 shadow-lg hover-lift">
            <h2 className="mb-6 text-[#1B5E20] flex items-center gap-2">
              <span>📊</span> Breakdown
            </h2>
            
            <div className="grid md:grid-cols-3 gap-6">
              {/* Transport */}
              <div className="bg-[#E1F5FE] rounded-2xl p-6 text-center hover-lift transition-smooth border-2 border-[#4FC3F7]">
                <div className="w-16 h-16 mx-auto bg-[#4FC3F7] rounded-full flex items-center justify-center shadow-md mb-4">
                  <Car className="w-8 h-8 text-white" />
                </div>
                <p className="text-sm text-[#424242] mb-2">Transport</p>
                <p className="text-4xl text-[#1B5E20] mb-1">{transportPct}%</p>
                <p className="text-sm text-[#424242]">{currentSummary.breakdown.transportation} kg CO₂</p>
              </div>

              {/* Energy */}
              <div className="bg-[#FFF3E0] rounded-2xl p-6 text-center hover-lift transition-smooth border-2 border-[#FFB74D]">
                <div className="w-16 h-16 mx-auto bg-[#FFB74D] rounded-full flex items-center justify-center shadow-md mb-4">
                  <Home className="w-8 h-8 text-white" />
                </div>
                <p className="text-sm text-[#424242] mb-2">Energy</p>
                <p className="text-4xl text-[#1B5E20] mb-1">{energyPct}%</p>
                <p className="text-sm text-[#424242]">{currentSummary.breakdown.energy} kg CO₂</p>
              </div>

              {/* Diet */}
              <div className="bg-[#E8F5E9] rounded-2xl p-6 text-center hover-lift transition-smooth border-2 border-[#A8E063]">
                <div className="w-16 h-16 mx-auto bg-[#A8E063] rounded-full flex items-center justify-center shadow-md mb-4">
                  <Utensils className="w-8 h-8 text-white" />
                </div>
                <p className="text-sm text-[#424242] mb-2">Diet</p>
                <p className="text-4xl text-[#1B5E20] mb-1">{dietPct}%</p>
                <p className="text-sm text-[#424242]">{currentSummary.breakdown.food} kg CO₂</p>
              </div>
            </div>
          </div>

          {/* Top 3 Recommendations */}
          {recommendations.length > 0 && (
            <div className="bg-white/80 backdrop-blur-sm rounded-3xl p-8 shadow-lg hover-lift">
              <h2 className="mb-6 text-[#1B5E20] flex items-center gap-2">
                💡 Recommended Actions
              </h2>
              
              <div className="space-y-4">
                {recommendations.map((rec, index) => (
                  <div
                    key={index}
                    className={`p-6 rounded-2xl shadow-md hover-lift transition-smooth border-2 ${
                      rec.category === 'transport'
                        ? 'bg-[#E1F5FE] border-[#4FC3F7]'
                        : rec.category === 'energy'
                        ? 'bg-[#FFF3E0] border-[#FFB74D]'
                        : 'bg-[#E8F5E9] border-[#A8E063]'
                    }`}
                  >
                    <div className="flex items-center justify-between gap-4">
                      <div className="flex items-center gap-4 flex-1">
                        <div className="text-4xl">{rec.emoji}</div>
                        <div className="flex-1">
                          <p className="text-lg text-[#1B5E20]">{rec.action}</p>
                        </div>
                      </div>
                      <div className="text-right">
                        <div className="bg-gradient-to-r from-[#A8E063] to-[#56AB2F] text-white px-4 py-2 rounded-full shadow-md">
                          <p className="text-xl">−{rec.savings}</p>
                          <p className="text-xs opacity-90">kg CO₂</p>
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
